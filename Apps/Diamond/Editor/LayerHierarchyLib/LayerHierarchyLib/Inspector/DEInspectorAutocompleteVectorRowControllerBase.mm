/*
 * Copyright (c) Meta Platforms, Inc. and affiliates.
 *
 * Licensed under the Apache License, Version 2.0 (the "License");
 * you may not use this file except in compliance with the License.
 * You may obtain a copy of the License at
 *
 *     http://www.apache.org/licenses/LICENSE-2.0
 *
 * Unless required by applicable law or agreed to in writing, software
 * distributed under the License is distributed on an "AS IS" BASIS,
 * WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
 * See the License for the specific language governing permissions and
 * limitations under the License.
 */

#import "DEInspectorAutocompleteVectorRowControllerBase.h"

#import <DEReportObjC/DEReportObjC.h>
#import <EditorLib/DEPortValueComponentResponder.h>
#import <EditorUtils/DEScrubbing.h>
#import <EditorUtils/DEValueScrubbingGestureRecognizer.h>
#import <Inspector/DEInspectorAutocompleteTextField.h>
#import <Inspector/DEInspectorColorPalette.h>
#import <Inspector/DEInspectorRow.h>
#import <Model/DETypeInfo+Utils.h>
#import <Model/DEValueFormatter.h>
#import <Model/DEValueType.h>
#import <Utils/NSArray+DAdditions.h>
#import <ViewUtils/DEMultiParameterAction.h>

#import "DEInspectorScrollUtils.h"
#import "DEInspectorVectorActions.h"

using namespace diamond;

using namespace diamond::engine;
using namespace diamond::inspector;

@interface DEInspectorAutocompleteVectorRowControllerBase () <NSTextFieldDelegate,
                                                              DEInspectorAutocompleteTextFieldResponder>
@end

@implementation DEInspectorAutocompleteVectorRowControllerBase {
  BOOL _userEditing;
}

- (NSArray<NSView *> *)keyViews
{
  return [_textFields map:^id(DEInspectorAutocompleteTextField *textField) {
    return textField.viewForKeyViewLoop;
  }];
}

- (instancetype)initWithPortController:(id<DEAutocompleteVectorPortController>)portController
                         contentLayout:(id<DEInspectorRowContentLayout>)contentLayout
{
  self = [super init];
  if (!self) {
    return nil;
  }
  _portController = portController;

  _row = [[DEInspectorRow alloc] initWithLayoutType:DEInspectorRowLayoutTypeHorizontal];
  _row.delegate = self;
  _row.contentLayout = contentLayout;

  return self;
}

- (void)updateTextFieldsAfterValueChanges
{
  // Update the appearance of all our fields based on the new value
  [_textFields enumerateObjectsUsingBlock:^(DEInspectorAutocompleteTextField *textField, NSUInteger idx, BOOL *stop) {
    if (!textField.isFirstResponder) {
      [self updateField:textField subportIndex:idx components:self->_componentValues];
    }
  }];
}

- (BOOL)rowControllerHandlesMultipleSelection
{
  return NO;
}

- (void)onValueChange:(DEValue *)value
{
}

- (void)onValuesChange:(NSDictionary<NSNumber *, DEValue *> *)values
{
}

- (void)onPortBindingsChange
{
}

- (void)onParentLayoutEnabledChange
{
}

- (void)onPortsChange
{
}

- (BOOL)rowShouldShowPortPublishButton:(DEInspectorRow *)row
{
  return [super rowShouldShowPortPublishButton:row];
}

- (BOOL)rowCanPublishComponents:(DEInspectorRow *)row
{
  return [super rowCanPublishComponents:row];
}

- (BOOL)rowShouldShowPortPublishButton:(DEInspectorRow *)row forComponent:(NSUInteger)component
{
  return NO;
}

- (BOOL)canClickComponent:(NSUInteger)component ofRow:(DEInspectorRow *)row
{
  return NO;
}

#pragma mark - Text Events

- (void)_updateTextAfterEndingEditing:(DEInspectorAutocompleteTextField *)field subportIndex:(NSUInteger)subportIndex
{
  // We try to match the entered text to see if we can use an autocomplete option here.
  // If we can't then we will reset back to being a DimensionType::FIXED on this axis
  const auto maybeOption = [field bestMatchingAutocompleteOptionWithText:field.value];

  // Update our component values and notify
  if (_userEditing) {
    [self updateValuesWithComponents:_componentValues
                      componentIndex:subportIndex
                               field:field
                              option:maybeOption
                 overrideMixedValues:NO];
  }

  // Update the text field
  [self updateField:field subportIndex:subportIndex components:_componentValues];
}

- (void)controlTextDidBeginEditing:(NSNotification *)notification
{
  _userEditing = YES;
  [[self de_sendAction] onBeginEditingForRowController:self];

  NSUInteger subportIndex = [self _subportIndexForNotification:notification];
  if (subportIndex != NSNotFound) {
    DEInspectorAutocompleteTextField *field = _textFields[subportIndex];
    // Default the color back to normal when we begin editing so it doesn't look disabled
    field.textColor = palette::text([self.bindingInfo isComponentBound:subportIndex], self.bindingInfo.isDelegated);
  }
}

- (void)controlTextDidEndEditing:(NSNotification *)notification
{
  // We may have ended editing with an empty text field. For numerical fields that's not ok.
  // So we reformat the value we have.
  NSUInteger subportIndex = [self _subportIndexForNotification:notification];
  if (subportIndex != NSNotFound) {
    DEInspectorAutocompleteTextField *field = _textFields[subportIndex];
    [self _updateTextAfterEndingEditing:field subportIndex:subportIndex];
  }

  // We'll get this notification even when controlTextDidBeginEditing: is not called, so only balance
  // sendAction calls if we know that it was called.
  if (_userEditing) {
    [[self de_sendAction] onEndEditingForRowController:self];
    _userEditing = NO;
  }
}

- (void)controlTextDidChange:(NSNotification *)notification
{
  scrollRowToVisible((NSView *)[notification object]);

  NSUInteger subportIndex = [self _subportIndexForNotification:notification];
  if (subportIndex != NSNotFound) {
    DEInspectorAutocompleteTextField *field = _textFields[subportIndex];
    // Mutate our current value based on the field value + option
    // We don't want to update our NSTextField value here as we are currently editing
    // We also don't want to match any autocomplete options here as it can mess up editing
    [self updateValuesWithComponents:_componentValues
                      componentIndex:subportIndex
                               field:field
                              option:std::nullopt
                 overrideMixedValues:YES];
  }
}

- (void)autocompleteField:(DEInspectorAutocompleteTextField *)field
  didSelectAutocompleteOption:(const DEInspectorAutocompleteOption &)option
{
  [self updateValuesWithComponents:_componentValues
                    componentIndex:[_textFields indexOfObject:field]
                             field:field
                            option:option
               overrideMixedValues:YES];
}

#pragma mark - Scrubbing

- (void)onScrub:(DEValueScrubbingGestureRecognizer *)recognizer
{
  if (!self.isEditable) {
    return;
  }

  DEInspectorAutocompleteTextField *textField = (DEInspectorAutocompleteTextField *)recognizer.view;
  const NSUInteger subportIndex = [_textFields indexOfObjectIdenticalTo:textField];
  // Only continue if our subport index was found AND that component is editable
  if (subportIndex == NSNotFound || !_componentValues[subportIndex].isEditable || !textField.editable) {
    return;
  }

  if (recognizer.state == NSGestureRecognizerStateBegan) {
    [[self de_sendAction] valueDidBeginScrubbing];
  } else if (recognizer.state == NSGestureRecognizerStateChanged) {
    CGFloat deltaX =
      floor([recognizer translationInView:textField].x - [recognizer previousTranslationInView:textField].x);
    DETypeInfo *typeInfo = [_portController scrubbingTypeForTypeInfo:_typeInfo];
    DEFloat multiplier = multiplierForInteractiveScrubOfType(typeInfo, [NSEvent modifierFlags]);

    DEValue *valueForComponent = _componentValues[subportIndex].componentValue;

    DEFloat newValue = [_portController currentFloatValueForScrubbing:valueForComponent];
    newValue = [typeInfo constrainFloatValue:newValue + deltaX * multiplier];
    DEValue *value = [_portController valueAfterScrubbingFloat:newValue
                                          usingEngineDimension:valueForComponent.dimensionValue];

    _componentValues[subportIndex].updateWithValue(value);

    [self updateField:textField subportIndex:subportIndex components:_componentValues];
    [self updateValuesWithComponents:_componentValues
                      componentIndex:subportIndex
                               field:textField
                              option:std::nullopt
                 overrideMixedValues:YES];
  } else {
    [[self de_sendAction] valueDidEndScrubbing];
  }
}

- (BOOL)control:(NSControl *)control textView:(NSTextView *)textView doCommandBySelector:(SEL)selector
{
  const NSUInteger subportIndex = [self _subportIndexForTextField:(NSTextField *)control];

  if (sel_isEqual(selector, @selector(cancelOperation:))) {
    [[control window] makeFirstResponder:nil];
    return YES;
  }

  if (sel_isEqual(selector, @selector(insertNewline:))) {
    [textView selectAll:self];

    // Give our field a chance to do things like resolve math or apply constraints
    if (subportIndex != NSNotFound) {
      [self _updateTextAfterEndingEditing:_textFields[subportIndex] subportIndex:subportIndex];
    }
    return YES;
  }

  const ScrubCommand command = scrubCommandForSelector(selector, NO);
  const ScrubSize size = command.size;
  if (size == ScrubSize::None) {
    return NO;
  }
  if (subportIndex == NSNotFound) {
    return NO;
  }

  DETypeInfo *typeInfo = [_portController scrubbingTypeForTypeInfo:_typeInfo];

  DEValue *valueForComponent = _componentValues[subportIndex].componentValue;

  DEFloat newValue = [_portController currentFloatValueForScrubbing:valueForComponent];
  if (valueForComponent.dimensionValue.type == diamond::engine::DimensionType::PERCENTAGE ||
      (DEValueTypeIsFloat(typeInfo.type) && typeInfo.subtype.floatSubtype == DEValueSubtypeFloat::Percent)) {
    newValue =
      [typeInfo constrainFloatValue:scrubPercent(newValue, size, command.direction, typeInfo.autoSentinelValue)];
  } else {
    newValue = [typeInfo constrainFloatValue:scrubFloat(newValue, size, command.direction, typeInfo.autoSentinelValue)];
  }
  DEValue *value = [_portController valueAfterScrubbingFloat:newValue
                                        usingEngineDimension:valueForComponent.dimensionValue];

  _componentValues[subportIndex].updateWithValue(value);

  DEInspectorAutocompleteTextField *textField = _textFields[subportIndex];
  [self updateField:textField subportIndex:subportIndex components:_componentValues];
  [self updateValuesWithComponents:_componentValues
                    componentIndex:subportIndex
                             field:textField
                            option:std::nullopt
               overrideMixedValues:YES];
  return YES;
}

#pragma mark - Updating Value Helpers

- (void)updateValuesWithComponents:(std::vector<DEInspectorAutocompleteValue> &)components
                    componentIndex:(NSUInteger)index
                             field:(DEInspectorAutocompleteTextField *)field
                            option:(std::optional<DEInspectorAutocompleteOption>)option
               overrideMixedValues:(BOOL)overrideMixedValues
{
  DEReportMustFix(@"Must be overridden by subclasses");
}

- (void)updateField:(DEInspectorAutocompleteTextField *)field
       subportIndex:(NSUInteger)index
         components:(const std::vector<DEInspectorAutocompleteValue> &)valueComponents
{
  DEReportMustFix(@"Must be overridden by subclasses");
}

#pragma mark - Helpers

- (NSUInteger)_subportIndexForTextField:(NSTextField *)textField
{
  return
    [_textFields indexOfObjectPassingTest:^BOOL(DEInspectorAutocompleteTextField *field, NSUInteger idx, BOOL *stop) {
      return [field ownsTextField:textField];
    }];
}

- (NSUInteger)_subportIndexForNotification:(NSNotification *)notification
{
  return [self _subportIndexForTextField:(NSTextField *)[notification object]];
}

@end
