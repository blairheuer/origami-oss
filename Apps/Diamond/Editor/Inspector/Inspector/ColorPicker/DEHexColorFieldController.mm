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

#import "DEHexColorFieldController.h"

#import <EngineTypeAdapter/objc_interop.h>
#import <Inspector/DEInspectorTextField.h>
#import <Model/DETypeInfo.h>
#import <Model/DEValue.h>
#import <Model/DEValueFormatter.h>
#import <Model/DEValueType.h>
#import <Utils/DESafeAccess.h>

NS_ASSUME_NONNULL_BEGIN

@interface DEHexColorFieldController () <NSTextFieldDelegate>
@end

@implementation DEHexColorFieldController {
  DEInspectorTextField *_textField;
  DEInspectorTextField *_alphaField;
  __weak id<DERGBAChange> _delegate;
}

- (instancetype)initWithDelegate:(id<DERGBAChange>)delegate
                       textField:(DEInspectorTextField *)textField
                      alphaField:(nullable DEInspectorTextField *)alphaField
{
  self = [super init];
  if (!self) {
    return nil;
  }

  _delegate = delegate;

  _textField = textField;
  _textField.delegate = self;

  _alphaField = alphaField;
  if (_alphaField) {
    _alphaField.delegate = self;
  }

  // Initial state
  _textField.value = @"000000";
  if (_alphaField) {
    _alphaField.value = @"100";
  }

  return self;
}

- (void)setColor:(diamond::engine::hsva)color
{
  if (_color == color) {
    return;
  }
  _color = color;

  const diamond::engine::rgba rgbColor = diamond::engine::HSVATORGBA(color);
  _textField.value = diamond::toNSString(diamond::engine::RGBATOHEX(rgbColor, true));

  if (_alphaField) {
    _alphaField.value = [NSString stringWithFormat:@"%.0f", color.a * 100.0f];
  }
}

#pragma mark - Text Events

- (BOOL)control:(NSControl *)control textView:(NSTextView *)textView doCommandBySelector:(SEL)selector
{
  return NO;
}

- (void)controlTextDidBeginEditing:(NSNotification *)notification
{
}

- (BOOL)isValidHexColorString:(NSString *)tString
{
  NSString *string = [tString copy];
  if ([tString hasPrefix:@"#"]) {
    string = [tString substringFromIndex:1];
  }

  // Create character set
  NSCharacterSet *validChars = [NSCharacterSet characterSetWithCharactersInString:@"1234567890ABCDEFabcdef"];
  validChars = [validChars invertedSet];

  NSRange range = [string rangeOfCharacterFromSet:validChars];
  return (NSNotFound == range.location);
}

- (void)controlTextDidEndEditing:(NSNotification *)notification
{
  NSControl *control = notification.object;

  DEInspectorTextField *textField = DESafeCastToClass(control, DEInspectorTextField);
  if (_alphaField && textField == _alphaField) {
    float alphaPercent = [_alphaField.value floatValue];
    alphaPercent = std::clamp(alphaPercent, 0.0f, 100.0f);
    float alpha = alphaPercent / 100.0f;
    diamond::engine::hsva newColor = _color;
    newColor.a = alpha;
    [_delegate colorChanged:newColor];
    return;
  }

  // Handle hex field
  NSString *string = [_textField.value copy];

  diamond::engine::rgba rgbColor = diamond::engine::HEXTORGBA(diamond::fromNSString(string));

  // When the string is valid and has all components including alpha we set it too, otherwise we just pass it.
  if (!([self isValidHexColorString:string] && string.length >= 8)) {
    rgbColor.a = _color.a;
  }

  // If possible, use alpha from field
  if (_alphaField) {
    float alphaPercent = [_alphaField.value floatValue];
    alphaPercent = std::clamp(alphaPercent, 0.0f, 100.0f);
    rgbColor.a = alphaPercent / 100.0f;
  }

  [_delegate colorChanged:diamond::engine::RGBATOHSVA(rgbColor)];
}

- (void)controlTextDidChange:(NSNotification *)notification
{
}

@end

NS_ASSUME_NONNULL_END
