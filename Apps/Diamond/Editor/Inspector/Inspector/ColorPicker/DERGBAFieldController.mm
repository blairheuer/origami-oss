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

#import "DERGBAFieldController.h"

#import <DEReportObjC/DEReportObjC.h>
#import <EditorUtils/DEScrubbing.h>
#import <EditorUtils/DEValueScrubbingGestureRecognizer.h>
#import <Inspector/DEInspectorTextField.h>
#import <Model/DETypeInfo.h>
#import <Model/DETypeInfo+Utils.h>
#import <Model/DEValue.h>
#import <Model/DEValueFormatter.h>
#import <Model/DEValueType.h>
#import <Utils/DESafeAccess.h>

using namespace diamond;

NS_ASSUME_NONNULL_BEGIN

typedef NS_ENUM(NSUInteger, DERGBAFieldComponent) {
  DERGBAFieldComponentRed = 0,
  DERGBAFieldComponentGreen = 1,
  DERGBAFieldComponentBlue = 2,
  DERGBAFieldComponentAlpha = 3,
};

@interface DERGBAFieldController () <NSTextFieldDelegate>
@end

@implementation DERGBAFieldController {
  NSArray<DEInspectorTextField *> *_fields;
  DEValueFormatter *_formatter;
  DETypeInfo *_int255Type;
  DETypeInfo *_int100Type;
  __weak id<DERGBAChange> _delegate;
}

- (instancetype)initWithDelegate:(id<DERGBAChange>)delegate
                    redTextField:(DEInspectorTextField *)redTextField
                  greenTextField:(DEInspectorTextField *)greenTextField
                   blueTextField:(DEInspectorTextField *)blueTextField
                  alphaTextField:(DEInspectorTextField *)alphaTextField
{
  self = [super init];
  if (!self) {
    return nil;
  }

  _delegate = delegate;

  redTextField.delegate = self;
  greenTextField.delegate = self;
  blueTextField.delegate = self;
  alphaTextField.delegate = self;

  [redTextField addGestureRecognizer:[[DEValueScrubbingGestureRecognizer alloc] initWithTarget:self
                                                                                        action:@selector(onScrub:)]];

  [greenTextField addGestureRecognizer:[[DEValueScrubbingGestureRecognizer alloc] initWithTarget:self
                                                                                          action:@selector(onScrub:)]];

  [blueTextField addGestureRecognizer:[[DEValueScrubbingGestureRecognizer alloc] initWithTarget:self
                                                                                         action:@selector(onScrub:)]];

  [alphaTextField addGestureRecognizer:[[DEValueScrubbingGestureRecognizer alloc] initWithTarget:self
                                                                                          action:@selector(onScrub:)]];

  // Initialize the empty state:
  redTextField.value = @"0";
  greenTextField.value = @"0";
  blueTextField.value = @"0";
  alphaTextField.value = @"0";

  _fields = @[ redTextField, greenTextField, blueTextField, alphaTextField ];
  _formatter = [DEValueFormatter new];
  DEValueSubtype subtype = {.integerSubtype = DEValueSubtypeInteger::Generic};
  _int255Type = [[DETypeInfo alloc] initWithType:DEValueType::INTEGER
                                         subtype:subtype
                                    maximumValue:[DEValue valueWithInteger:255]
                                    minimumValue:[DEValue valueWithInteger:0]
                               autoSentinelValue:nil
                                dependencyVector:{}];

  _int100Type = [[DETypeInfo alloc] initWithType:DEValueType::INTEGER
                                         subtype:subtype
                                    maximumValue:[DEValue valueWithInteger:100]
                                    minimumValue:[DEValue valueWithInteger:0]
                               autoSentinelValue:nil
                                dependencyVector:{}];

  return self;
}

- (void)setColor:(diamond::engine::hsva)color
{
  if (_color == color) {
    return;
  }
  _color = color;

  const diamond::engine::rgba rgbColor = diamond::engine::HSVATORGBA(color);
  const diamond::engine::irgba intColor = diamond::engine::irgba(rgbColor);
  _fields[DERGBAFieldComponentRed].value = [@(intColor.r) stringValue];
  _fields[DERGBAFieldComponentGreen].value = [@(intColor.g) stringValue];
  _fields[DERGBAFieldComponentBlue].value = [@(intColor.b) stringValue];
  _fields[DERGBAFieldComponentAlpha].value = [@(intColor.a) stringValue];
}

#pragma mark - Text Events

- (BOOL)control:(NSControl *)control textView:(NSTextView *)textView doCommandBySelector:(SEL)selector
{
  const ScrubCommand command = scrubCommandForSelector(selector, NO);
  const ScrubSize size = command.size;
  if (size == ScrubSize::None) {
    return NO;
  }

  NSTextField *textField = DESafeCastToClass(control, NSTextField);
  if (!textField) {
    DEReportMustFix(@"control should be of type NSTextField");
    return NO;
  }

  const NSUInteger index = [self _indexForTextField:textField];
  const DERGBAFieldComponent component = static_cast<DERGBAFieldComponent>(index);
  DEInspectorTextField *field = _fields[index];
  const diamond::engine::Float v = [self _formatStringValue:field.value
                                           withScrubCommand:command
                                          forColorComponent:component];

  [self _updateColorForComponent:component value:v];

  return YES;
}

- (void)controlTextDidBeginEditing:(NSNotification *)notification
{
}

- (NSUInteger)_indexForTextField:(NSTextField *)textField
{
  return [_fields indexOfObjectPassingTest:^BOOL(DEInspectorTextField *field, NSUInteger idx, BOOL *stop) {
    return [field ownsTextField:textField];
  }];
}

- (const diamond::engine::Float)_formatStringValue:(NSString *)string
                                  withScrubCommand:(const ScrubCommand)command
                                 forColorComponent:(DERGBAFieldComponent)component
{
  switch (component) {
    case DERGBAFieldComponentRed:
    case DERGBAFieldComponentGreen:
    case DERGBAFieldComponentBlue: {
      DEValue *value = [_formatter valueFromString:string typeInfo:_int255Type];
      DEInteger newValue = scrubInteger(value.integerValue, command.size, command.direction, nil);
      newValue = [_int255Type constrainIntegerValue:newValue];
      return static_cast<double>(newValue) / 255.;
    }
    case DERGBAFieldComponentAlpha: {
      DEValue *value = [_formatter valueFromString:string typeInfo:_int100Type];
      DEInteger newValue = scrubInteger(value.integerValue, command.size, command.direction, nil);
      newValue = [_int100Type constrainIntegerValue:newValue];
      return static_cast<double>(newValue) / 100.;
    }
    default:
      DE_SWITCH_UNEXPECTED_VALUE_REPORT_AND_ABORT(DERGBAFieldComponent, component);
  }
}

- (const diamond::engine::Float)_formatStringValue:(NSString *)string forColorComponent:(DERGBAFieldComponent)component
{
  switch (component) {
    case DERGBAFieldComponentRed:
    case DERGBAFieldComponentGreen:
    case DERGBAFieldComponentBlue: {
      DEValue *value = [_formatter valueFromString:string typeInfo:_int255Type];
      return value.floatValue / 255.;
    }
    case DERGBAFieldComponentAlpha: {
      DEValue *value = [_formatter valueFromString:string typeInfo:_int100Type];
      return value.floatValue / 100.;
    }
    default:
      DE_SWITCH_UNEXPECTED_VALUE_REPORT_AND_ABORT(DERGBAFieldComponent, component);
  }
}

- (void)_updateColorForComponent:(DERGBAFieldComponent)component value:(const diamond::engine::Float)v
{
  diamond::engine::rgba rgbColor = diamond::engine::HSVATORGBA(_color);
  switch (component) {
    case DERGBAFieldComponentRed:
      rgbColor.r = v;
      break;
    case DERGBAFieldComponentGreen:
      rgbColor.g = v;
      break;
    case DERGBAFieldComponentBlue:
      rgbColor.b = v;
      break;
    case DERGBAFieldComponentAlpha:
      rgbColor.a = v;
      break;
    default:
      DE_SWITCH_UNEXPECTED_VALUE_REPORT(DERGBAFieldComponent, component);
      break;
  }

  [_delegate colorChanged:diamond::engine::RGBATOHSVA(rgbColor)];
}

- (void)controlTextDidEndEditing:(NSNotification *)notification
{
  NSTextField *textField = DESafeCastToClass(notification.object, NSTextField);
  if (!textField) {
    DEReportMustFix(@"notification.object should be of type NSTextField");
    return;
  }
  const NSUInteger index = [self _indexForTextField:textField];
  const DERGBAFieldComponent component = static_cast<DERGBAFieldComponent>(index);

  DEInspectorTextField *field = _fields[index];
  const diamond::engine::Float v = [self _formatStringValue:field.value forColorComponent:component];
  [self _updateColorForComponent:component value:v];
}

- (void)controlTextDidChange:(NSNotification *)notification
{
}

- (void)onScrub:(DEValueScrubbingGestureRecognizer *)recognizer
{
  DEInspectorTextField *field = DESafeCastToClass(recognizer.view, DEInspectorTextField);
  if (!field) {
    DEReportMustFix(@"recognizer.view should be of type DEInspectorTextField");
    return;
  }

  const NSUInteger index = [_fields indexOfObject:field];
  const DERGBAFieldComponent component = static_cast<DERGBAFieldComponent>(index);

  if (recognizer.state == NSGestureRecognizerStateChanged) {
    const CGFloat deltaX =
      floor([recognizer translationInView:field].x - [recognizer previousTranslationInView:field].x);

    DETypeInfo *const typeInfo = (DERGBAFieldComponentAlpha == component) ? _int100Type : _int255Type;
    const diamond::engine::Float divider = (DERGBAFieldComponentAlpha == component) ? 100. : 255.;
    const DEFloat multiplier = multiplierForInteractiveScrubOfType(typeInfo, [NSEvent modifierFlags]);
    DEValue *const value = [_formatter valueFromString:field.value typeInfo:typeInfo];
    const DEInteger newValue = [typeInfo constrainIntegerValue:value.integerValue + deltaX * multiplier];

    const diamond::engine::Float v = static_cast<diamond::engine::Float>(newValue) / divider;

    [self _updateColorForComponent:component value:v];
  }
}

@end

NS_ASSUME_NONNULL_END
