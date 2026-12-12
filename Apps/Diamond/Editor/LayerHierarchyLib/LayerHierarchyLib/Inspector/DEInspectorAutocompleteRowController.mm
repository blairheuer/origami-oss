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

#import "DEInspectorAutocompleteRowController.h"

#import <DEReportObjC/DEReportObjC.h>
#import <EditorLib/DEPortValueComponentResponder.h>
#import <EditorUtils/DEScrubbing.h>
#import <EditorUtils/DEValueScrubbingGestureRecognizer.h>
#import <Inspector/DEInspectorAutocompleteTextField.h>
#import <Inspector/DEInspectorColorPalette.h>
#import <Inspector/DEInspectorRow.h>
#import <Model/DEInspectorLayerPortLayoutInfo.h>
#import <Model/DEPatchModel+Classifications.h>
#import <Model/DEPortBindingModel.h>
#import <Model/DEPortModel.h>
#import <Model/DETypeInfo.h>
#import <Model/DETypeInfo+Mutations.h>
#import <Model/DETypeInfo+Utils.h>
#import <Model/DEValue.h>
#import <Model/DEValueFormatter.h>
#import <Model/DEValueType.h>
#import <DiamondPreferences/DEPreferences.h>
#import <Utils/DSetterDefines.h>
#import <Utils/NSArray+DAdditions.h>
#import <ViewUtils/DEMultiParameterAction.h>

#import "DEInspectorScrollUtils.h"
#import "DEInspectorVectorActions.h"

using namespace diamond;

using namespace diamond::engine;
using namespace diamond::inspector;

@interface DEInspectorAutocompleteRowController () <NSTextFieldDelegate, DEInspectorAutocompleteTextFieldResponder>
@end

@implementation DEInspectorAutocompleteRowController {
  DEValueFormatter *_formatter;
  DEInspectorAutocompleteTextField *_textField;
  DEValue *_currentValue;
  BOOL _userEditing;
  id<DEAutocompletePortController> _portController;
  DETypeInfo *_typeInfo;
  DEInspectorLayerPortLayoutInfo *_layerPortInfo;
}

- (NSArray<NSView *> *)keyViews
{
  return @[ _textField.viewForKeyViewLoop ];
}

- (instancetype)initWithValueFormatter:(DEValueFormatter *)valueFormatter
                        portController:(id<DEAutocompletePortController>)portController
{
  self = [super init];
  if (!self) {
    return nil;
  }
  _formatter = valueFormatter;
  _portController = portController;

  _textField = [[DEInspectorAutocompleteTextField alloc] initWithFrame:CGRectZero];
  _textField.delegate = self;

  // Check if we support scrubbing and add the gesture if needed
  if ([_portController scrubbingSupported]) {
    DEValueScrubbingGestureRecognizer *recognizer =
      [[DEValueScrubbingGestureRecognizer alloc] initWithTarget:self action:@selector(onScrub:)];
    [_textField addGestureRecognizer:recognizer];
  }

  _row.values = @[ _textField ];

  return self;
}

- (void)onValueChange:(DEValue *)value
{
  DSetterReturnIfEqualPointers_DOES_NOT_CHECK_OBJECT_EQUALITY_AND_SHOULD_RARELY_BE_USED(_currentValue, value);
  _currentValue = value;

  if ([_textField isFirstResponder] && _userEditing) {
    return;
  }
  [self updateTextField];
}

- (void)updateTextField
{
  _textField.value = [_portController stringValueForValue:_currentValue];
}

- (void)onPortBindingsChange
{
  const BOOL bound = self.bindingInfo.isBound;
  const BOOL delegated = self.bindingInfo.isDelegated;
  _textField.editable = !bound && !delegated && self.isEditable;
  _textField.backgroundColor = palette::background(bound, delegated);
  _textField.borderColor = palette::border(bound, delegated);
  _textField.textColor = palette::text(bound, delegated);
}

- (void)onParentLayoutEnabledChange
{
  DEPortModel *port = self.ports.firstObject;
  DEPatchInstance *instance = [self.patchInfoDelegate patchInstanceForPort:self.ports.firstObject];

  // Pass in the patch model if normalization is not enabled, so that we can fallback to old behavior.
  _layerPortInfo = [[DEInspectorLayerPortLayoutInfo alloc] initWithPatchInstance:instance
                                                                         forPort:port
                                                                        provider:self.patchInfoDelegate];

  BOOL supportsAutosizing = _layerPortInfo.supportsAutosizing;
  _textField.autoCompleteOptions = [_portController autocompleteOptionsForLayer:YES
                                                                       inLayout:self.parentLayoutEnabled
                                                                   supportsAuto:supportsAutosizing];

  [self updateTextField];
}

- (void)onPortsChange
{
  _typeInfo = self.ports.firstObject.typeInfo;
}

- (BOOL)rowCanPublishComponents:(DEInspectorRow *)row
{
  return !self.bindingInfo.isBoundToEntirePort;
}

- (BOOL)rowShouldShowPortPublishButton:(DEInspectorRow *)row forComponent:(NSUInteger)component
{
  return YES;
}

- (BOOL)canClickComponent:(NSUInteger)component ofRow:(DEInspectorRow *)row
{
  return self.bindingInfo.isBoundToEntirePort || [self.bindingInfo isComponentBound:component];
}

#pragma mark - Text Events

- (void)controlTextDidBeginEditing:(NSNotification *)notification
{
  _userEditing = YES;
  [[self de_sendAction] onBeginEditingForRowController:self];

  _textField.textColor = palette::text(self.bindingInfo.isBoundToEntirePort, self.bindingInfo.isDelegated);
}

- (void)controlTextDidEndEditing:(NSNotification *)notification
{
  // We try to match the entered text to see if we can use an autocomplete option here.
  // If we can't then we will reset back to being a DimensionType::FIXED on this axis
  const auto maybeOption = [_textField bestMatchingAutocompleteOptionWithText:_textField.value];
  [self _updateValue:_currentValue field:_textField option:maybeOption];

  // We'll get this notification even when controlTextDidBeginEditing: is not called, so only balance
  // sendAction calls if we know that it was called.
  if (_userEditing) {
    [[self de_sendAction] onEndEditingForRowController:self];
    _userEditing = NO;
  }
}

- (void)autocompleteField:(DEInspectorAutocompleteTextField *)field
  didSelectAutocompleteOption:(const DEInspectorAutocompleteOption &)option
{
  [self _updateValue:_currentValue field:field option:option];
}

- (void)controlTextDidChange:(NSNotification *)notification
{
  scrollRowToVisible((NSView *)[notification object]);
  DEValue *_Nullable newValue = [_portController updatedValueWithCurrent:_currentValue
                                                             stringValue:_textField.value
                                                      autocompleteOption:std::nullopt
                                                          valueFormatter:_formatter];
  if (newValue) {
    [[self de_sendAction] onValueChange:newValue rowController:self];
    [_portController trackEventUpdateValue:newValue
                                  forPorts:[self.ports map:^(DEPortModel *portModel) {
                                    return @(portModel.identifier);
                                  }]];
  }
}

#pragma mark - Scrubbing

- (void)onScrub:(DEValueScrubbingGestureRecognizer *)recognizer
{
  if (!self.isEditable) {
    return;
  }

  if (recognizer.state == NSGestureRecognizerStateBegan) {
    [[self de_sendAction] valueDidBeginScrubbing];
  } else if (recognizer.state == NSGestureRecognizerStateChanged) {
    DEInspectorAutocompleteTextField *textField = (DEInspectorAutocompleteTextField *)recognizer.view;

    CGFloat deltaX =
      floor([recognizer translationInView:textField].x - [recognizer previousTranslationInView:textField].x);

    DETypeInfo *typeInfo = [_portController scrubbingTypeForTypeInfo:_typeInfo];
    DEFloat multiplier = multiplierForInteractiveScrubOfType(typeInfo, [NSEvent modifierFlags]);

    DEFloat newValue = [_portController currentFloatValueForScrubbing:_currentValue];
    newValue = [typeInfo constrainFloatValue:newValue + deltaX * multiplier];
    DEValue *value = [_portController valueAfterScrubbingFloat:newValue
                                          usingEngineDimension:_currentValue.dimensionValue];

    [self _updateField:textField value:value];
    [[self de_sendAction] onValueChange:value rowController:self];
  } else {
    [[self de_sendAction] valueDidEndScrubbing];
  }
}

- (BOOL)control:(NSControl *)control textView:(NSTextView *)textView doCommandBySelector:(SEL)selector
{
  if (sel_isEqual(selector, @selector(cancelOperation:))) {
    [[control window] makeFirstResponder:nil];
    return YES;
  }

  const ScrubCommand command = scrubCommandForSelector(selector, NO);
  const ScrubSize size = command.size;
  if (size == ScrubSize::None) {
    return NO;
  }

  DETypeInfo *typeInfo = [_portController scrubbingTypeForTypeInfo:_typeInfo];

  DEFloat newValue = [_portController currentFloatValueForScrubbing:_currentValue];
  newValue = [typeInfo constrainFloatValue:scrubFloat(newValue, size, command.direction, typeInfo.autoSentinelValue)];
  DEValue *value = [_portController valueAfterScrubbingFloat:newValue
                                        usingEngineDimension:_currentValue.dimensionValue];

  [self _updateField:_textField value:value];
  [[self de_sendAction] onValueChange:value rowController:self];
  return YES;
}

#pragma mark - Updating Value Helpers

- (void)_updateValue:(DEValue *)current
               field:(DEInspectorAutocompleteTextField *)field
              option:(std::optional<DEInspectorAutocompleteOption>)option
{
  // no-op if we pass an invalid field here
  if (!field) {
    return;
  }

  // Mutate our current value based on the field value + option
  DEValue *_Nullable newValue = [_portController updatedValueWithCurrent:current
                                                             stringValue:field.value
                                                      autocompleteOption:option
                                                          valueFormatter:_formatter];

  if (newValue) {
    // Update the text field
    [self _updateField:field value:newValue];

    // Notify that our value has changed
    [[self de_sendAction] onValueChange:newValue rowController:self];
    [_portController trackEventUpdateValue:newValue
                                  forPorts:[self.ports map:^(DEPortModel *portModel) {
                                    return @(portModel.identifier);
                                  }]];
  }
}

- (void)_updateField:(DEInspectorAutocompleteTextField *)field value:(DEValue *)value
{
  // Set our new values and the color based on if this is an autocompleted value or bound
  field.value = [_portController stringValueForValue:value];
  field.textColor = [_portController valueHasAutocompleteOption:value]
    ? palette::disabledText()
    : palette::text(self.bindingInfo.isBoundToEntirePort, self.bindingInfo.isDelegated);
}

@end
