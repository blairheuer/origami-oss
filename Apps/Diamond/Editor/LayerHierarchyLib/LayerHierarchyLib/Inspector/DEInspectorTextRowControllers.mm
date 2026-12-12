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

#import "DEInspectorTextRowControllers.h"

#import <EditorLib/DEPortValueComponentResponder.h>
#import <EditorUtils/DEScrubbing.h>
#import <EditorUtils/DEValueScrubbingGestureRecognizer.h>
#import <Inspector/DEInspectorColorPalette.h>
#import <Inspector/DEInspectorFlexiblePlaceholder.h>
#import <Inspector/DEInspectorLabel.h>
#import <Inspector/DEInspectorRow.h>
#import <Inspector/DEInspectorSlider.h>
#import <Inspector/DEInspectorTextField.h>
#import <Model/DEPortBindingModel.h>
#import <Model/DEPortModel.h>
#import <Model/DETypeInfo.h>
#import <Model/DETypeInfo+Utils.h>
#import <Model/DEValue.h>
#import <Model/DEValueFormatter.h>
#import <OrigamiUICore/DEUIWithSizeConstraints.h>
#import <ViewUtils/DEGraphicsUtils.h>
#import <ViewUtils/DEMultiParameterAction.h>

#import "DEInspectorScrollUtils.h"

using namespace diamond;

using namespace diamond::inspector;
using namespace origami::ui::core;

@interface DEInspectorTextRowController () <NSTextFieldDelegate>
@property (nonatomic, readonly, strong) DEValueFormatter *formatter;
@property (nonatomic, readonly, strong) DEInspectorTextField *textField;
- (void)onValueChange:(DEValue *)value NS_REQUIRES_SUPER;
- (void)onPortBindingsChange NS_REQUIRES_SUPER;
- (NSArray<__kindof NSView<DEUIWithSizeConstraints> *> *)additionalValueFields;
- (void)controlTextDidChange:(NSNotification *)notification NS_REQUIRES_SUPER;
@end

@implementation DEInspectorTextRowController {
  BOOL _userEditing;
  DEValue *_value;
  NSArray<__kindof NSView<DEUIWithSizeConstraints> *> *_previousAdditionalFieldValues;
}

- (instancetype)initWithValueFormatter:(DEValueFormatter *)valueFormatter
{
  self = [super init];
  if (!self) {
    return nil;
  }
  _formatter = valueFormatter;

  _textField = [[DEInspectorTextField alloc] initWithFrame:CGRectZero];
  _textField.delegate = self;

  return self;
}

- (NSArray<NSView *> *)keyViews
{
  return @[ _textField.viewForKeyViewLoop ];
}

/**
 For the most part we ignore values coming from the edtior when we're first responder. The editor sends us a
 constrained value on each keypress, but we don't want to replace what the user is typing.

 The _userEditing flag however allows us to apply the editor's value when we undo after hitting enter (or otherwise
 committing the edit) but are still first responder.
 */
- (void)onValueChange:(DEValue *)value
{
  if ([_textField isFirstResponder] && _userEditing) {
    return;
  }
  _value = value;
  [self _updateTextFieldAfterValueChanges];
}

- (void)onValuesChange:(NSDictionary<NSNumber *, DEValue *> *)values
{
  if ([_textField isFirstResponder] && _userEditing) {
    return;
  }
  _value = nil;
  [self _updateTextFieldAfterValueChanges];
}

- (void)_updateTextFieldAfterValueChanges
{
  if (_value) {
    _textField.value = [DEValueFormatter stringFromValue:_value typeInfo:self.typeInfo includeUnits:NO];
  } else if (self.ports.count > 1 /* Only show ... for multiple selection */) {
    _textField.value = NSLocalizedString(@"\u2026", @"");
  } else {
    _textField.value = @""; /* Default to empty string */
  }
}

- (void)onPortBindingsChange
{
  const BOOL bound = self.bindingInfo.isBound;
  const BOOL delegated = self.bindingInfo.isDelegated;
  _textField.editable = !bound && !delegated && self.isEditable;
  _textField.backgroundColor = palette::textFieldBackground(bound, delegated);
  _textField.borderColor = palette::bigSurBorder();
  _textField.textColor = palette::text(bound, delegated);
}

- (NSArray<__kindof NSView<DEUIWithSizeConstraints> *> *)additionalValueFields
{
  return nil;
}

- (void)onPortsChange
{
  BOOL hasNeverSetRowValues = _row.values.count == 0; // There should always be at least one value

  NSArray<__kindof NSView<DEUIWithSizeConstraints> *> *additionalFieldValues = [self additionalValueFields];
  if (hasNeverSetRowValues || ![additionalFieldValues isEqualToArray:_previousAdditionalFieldValues]) {
    _previousAdditionalFieldValues = [additionalFieldValues copy];

    NSArray<__kindof NSView<DEUIWithSizeConstraints> *> *values = @[ _textField ];
    if (_previousAdditionalFieldValues) {
      values = [values arrayByAddingObjectsFromArray:_previousAdditionalFieldValues];
    }

    _row.values = values;
  }
}

- (void)controlTextDidBeginEditing:(NSNotification *)notification
{
  _userEditing = YES;
  [[self de_sendAction] onBeginEditingForRowController:self];
}

- (void)controlTextDidEndEditing:(NSNotification *)notification
{
  if (_userEditing) {
    _userEditing = NO;
    [[self de_sendAction] onEndEditingForRowController:self];
  }

  // We may have ended editing with an empty text field. For numerical fields that's not ok.
  // So we reformat the value we have.
  DETypeInfo *typeInfo = self.typeInfo;
  NSString *string = _textField.value;
  DEValue *value = [_formatter valueFromString:string typeInfo:typeInfo];
  if (value) {
    if (DEValueTypeIsFloat(typeInfo.type)) {
      value = [DEValue valueWithFloat:[typeInfo constrainFloatValue:value.floatValue]];
    }
    _value = value;
  }
  [self _updateTextFieldAfterValueChanges];
}

// Called as the user types, so we do not clamp our values here.
// We only clamp values to min/max when scrubbing or when editing ends.
- (void)controlTextDidChange:(NSNotification *)notification
{
  NSText *text = notification.userInfo[@"NSFieldEditor"];
  scrollRowToVisible(_textField);
  NSString *string = _textField.value;
  DEValue *value = [_formatter valueFromString:string typeInfo:self.typeInfo];
  if (value) {
    [[self de_sendAction] onValueChange:value rowController:self range:text.selectedRange];
  }
}

- (void)onScrub:(DEValueScrubbingGestureRecognizer *)recognizer
{
  // Make sure we can edit this value
  if (!self.isEditable) {
    return;
  }

  DEValueType type = self.typeInfo.type;
  if (type != DEValueType::FLOAT && type != DEValueType::INTEGER) {
    return; // Scrubbing not enabled
  }

  if (recognizer.state == NSGestureRecognizerStateBegan) {
    [[self de_sendAction] valueDidBeginScrubbing];
  } else if (recognizer.state == NSGestureRecognizerStateChanged) {
    DEInspectorTextField *textField = (DEInspectorTextField *)recognizer.view;
    CGFloat deltaX =
      floor([recognizer translationInView:textField].x - [recognizer previousTranslationInView:textField].x);

    DETypeInfo *typeInfo = self.typeInfo;
    DEFloat multiplier = multiplierForInteractiveScrubOfType(typeInfo, [NSEvent modifierFlags]);
    DEValue *value = [_formatter valueFromString:textField.value typeInfo:typeInfo];

    if (typeInfo.type == DEValueType::FLOAT) {
      DEFloat currentValue = value.floatValue;
      DEFloat newValue;
      if (scrubIsFromNonZeroAutoSentinel(currentValue, typeInfo.autoSentinelValue)) {
        newValue = 0.0;
      } else {
        newValue = [typeInfo constrainFloatValue:currentValue + deltaX * multiplier];
      }
      [self _updateValue:[DEValue valueWithFloat:newValue]];
    } else if (typeInfo.type == DEValueType::INTEGER) {
      DEInteger newValue = [typeInfo constrainIntegerValue:value.integerValue + deltaX * multiplier];
      [self _updateValue:[DEValue valueWithInteger:newValue]];
    }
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

  DETypeInfo *typeInfo = self.typeInfo;
  DEValue *current = [_formatter valueFromString:_textField.value typeInfo:typeInfo];

  if (typeInfo.type == DEValueType::FLOAT) {
    DEFloat newValue;
    DEValueSubtype subtype = typeInfo.subtype;
    if (subtype.floatSubtype == DEValueSubtypeFloat::Percent ||
        subtype.floatSubtype == DEValueSubtypeFloat::CharacterSpacing) {
      newValue = scrubPercent(current.floatValue, size, command.direction, typeInfo.autoSentinelValue);
    } else {
      newValue = scrubFloat(current.floatValue, size, command.direction, typeInfo.autoSentinelValue);
    }
    newValue = [typeInfo constrainFloatValue:newValue];
    [self _updateValue:[DEValue valueWithFloat:newValue]];
    return YES;
  } else if (typeInfo.type == DEValueType::INTEGER) {
    DEInteger newValue = scrubInteger(current.integerValue, size, command.direction, typeInfo.autoSentinelValue);
    newValue = [typeInfo constrainIntegerValue:newValue];
    [self _updateValue:[DEValue valueWithInteger:newValue]];
    return YES;
  }
  return NO;
}

- (void)_updateValue:(DEValue *)value
{
  _textField.value = [DEValueFormatter stringFromValue:value typeInfo:self.typeInfo includeUnits:NO];
  [[self de_sendAction] onValueChange:value rowController:self range:DEMaxRange];
}

@end

@implementation DEInspectorFloatSliderRowController {
  DEInspectorSlider *_slider;
}

- (instancetype)initWithValueFormatter:(DEValueFormatter *)valueFormatter
{
  self = [super initWithValueFormatter:valueFormatter];
  if (!self) {
    return nil;
  }

  auto *const recognizer = [[DEValueScrubbingGestureRecognizer alloc] initWithTarget:self action:@selector(onScrub:)];
  [self.textField addGestureRecognizer:recognizer];

  return self;
}

- (void)onValueChange:(DEValue *)value
{
  [super onValueChange:value];
  _slider.minValue = 0;
  _slider.maxValue = 1;
  _slider.floatValue = value.floatValue;
}

- (NSArray<NSView<DEUIWithSizeConstraints> *> *)additionalValueFields
{
  if (!_slider) {
    _slider = [[DEInspectorSlider alloc] initWithFrame:CGRectZero];
    _slider.target = self;
    _slider.action = @selector(onSliderChange:);
  }
  return @[ _slider ];
}

- (void)onPortBindingsChange
{
  [super onPortBindingsChange];
  const BOOL bound = self.bindingInfo.isBound;
  const BOOL delegated = self.bindingInfo.isDelegated;
  _slider.enabled = !bound && !delegated && self.isEditable;
}

- (void)onSliderChange:(NSSlider *)sender
{
  const CGFloat proposedValue = _slider.floatValue;
  const CGFloat rounded = roundToFactor(proposedValue, 0.05);
  _slider.floatValue = rounded;
  DEValue *value = [DEValue valueWithFloat:rounded];
  self.textField.value = [DEValueFormatter stringFromValue:value typeInfo:self.typeInfo];
  [[self de_sendAction] onValueChange:value rowController:self];
}

- (void)controlTextDidChange:(NSNotification *)notification
{
  NSString *string = self.textField.value;
  DEValue *value = [self.formatter valueFromString:string typeInfo:self.typeInfo];
  if (value) {
    _slider.floatValue = value.floatValue;
    [super controlTextDidChange:notification];
  }
}

@end

@implementation DEInspectorFloatLabelRowController {
  DEInspectorLabel *_label;
}

- (instancetype)initWithValueFormatter:(DEValueFormatter *)valueFormatter
{
  self = [super initWithValueFormatter:valueFormatter];
  if (!self) {
    return nil;
  }

  auto *const recognizer = [[DEValueScrubbingGestureRecognizer alloc] initWithTarget:self action:@selector(onScrub:)];
  [self.textField addGestureRecognizer:recognizer];

  return self;
}

- (void)onValueChange:(DEValue *)value
{
  [super onValueChange:value];
  _label.text = NSLocalizedString(@"Seconds", @"");
}

- (void)onPortBindingsChange
{
  [super onPortBindingsChange];
  _label.textColor = palette::lightText();
}

- (NSArray<NSView<DEUIWithSizeConstraints> *> *)additionalValueFields
{
  if (!_label) {
    _label = [[DEInspectorLabel alloc] initWithFrame:CGRectZero];
  }
  return @[ _label ];
}

@end

@implementation DEInspectorNumberRowController

- (instancetype)initWithValueFormatter:(DEValueFormatter *)valueFormatter
{
  self = [super initWithValueFormatter:valueFormatter];
  if (!self) {
    return nil;
  }

  auto *const recognizer = [[DEValueScrubbingGestureRecognizer alloc] initWithTarget:self action:@selector(onScrub:)];
  [self.textField addGestureRecognizer:recognizer];

  return self;
}

- (NSArray<NSView<DEUIWithSizeConstraints> *> *)additionalValueFields
{
  return @[ [[DEInspectorFlexiblePlaceholder alloc] initWithFrame:CGRectZero] ];
}

@end
