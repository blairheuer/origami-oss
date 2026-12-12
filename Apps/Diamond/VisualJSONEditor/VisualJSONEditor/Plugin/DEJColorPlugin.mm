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

#import "DEJColorPlugin.h"

#import "DEJNode.h"
#import "DEJNodeType.h"

#pragma mark - DEJColorEditorView

@protocol DEJColorEditorViewDelegate <NSObject>
- (void)colorEditorView:(NSView *)view didChangeColor:(NSString *)hexString;
@end

@interface DEJColorEditorView : NSView <NSTextFieldDelegate>
@property (nonatomic, strong) NSColorWell *colorWell;
@property (nonatomic, strong) NSTextField *hexTextField;
@property (nonatomic, weak) id<DEJColorEditorViewDelegate> delegate;
@property (nonatomic, copy) NSString *hexString;
@end

@implementation DEJColorEditorView

- (instancetype)initWithFrame:(NSRect)frameRect
{
  if (self = [super initWithFrame:frameRect]) {
    [self setupViews];
  }
  return self;
}

- (void)setupViews
{
  CGFloat wellSize = 14.0;
  CGFloat spacing = 8.0;

  // Color well - native macOS control for color selection
  self.colorWell = [[NSColorWell alloc] initWithFrame:NSMakeRect(0, 0, wellSize, wellSize)];
  self.colorWell.bordered = YES;
  self.colorWell.target = self;
  self.colorWell.action = @selector(colorWellChanged:);
  if (@available(macOS 13.0, *)) {
    self.colorWell.colorWellStyle = NSColorWellStyleMinimal;
  }
  [self addSubview:self.colorWell];

  // Hex text field - editable, styled to match other cells
  CGFloat textFieldX = wellSize + spacing;
  self.hexTextField = [[NSTextField alloc] initWithFrame:NSMakeRect(textFieldX, 0, 80, 22)];
  self.hexTextField.font = [NSFont monospacedSystemFontOfSize:11 weight:NSFontWeightRegular];
  self.hexTextField.bezeled = NO;
  self.hexTextField.drawsBackground = NO;
  self.hexTextField.focusRingType = NSFocusRingTypeNone;
  self.hexTextField.editable = YES;
  self.hexTextField.selectable = YES;
  self.hexTextField.delegate = self;
  [self addSubview:self.hexTextField];
}

- (void)layout
{
  [super layout];

  CGFloat wellSize = 14.0;
  CGFloat spacing = 8.0;
  CGFloat height = NSHeight(self.bounds);

  // Center the color well vertically
  CGFloat wellY = (height - wellSize) / 2.0;
  self.colorWell.frame = NSMakeRect(0, wellY, wellSize, wellSize);

  // Position text field after the well, centered vertically
  CGFloat textFieldX = wellSize + spacing;
  CGFloat textFieldWidth = NSWidth(self.bounds) - textFieldX;
  CGFloat textFieldHeight = 18.0;
  CGFloat textFieldY = (height - textFieldHeight) / 2.0;
  self.hexTextField.frame = NSMakeRect(textFieldX, textFieldY, textFieldWidth, textFieldHeight);
}

- (void)setHexString:(NSString *)hexString
{
  _hexString = [hexString copy];
  self.hexTextField.stringValue = hexString ?: @"";

  NSColor *color = [DEJColorPlugin colorFromHexString:hexString];
  if (color) {
    self.colorWell.color = color;
  }
}

- (NSView *)hitTest:(NSPoint)point
{
  // Convert point to local coordinates
  NSPoint localPoint = [self convertPoint:point fromView:self.superview];

  // Check if the point is in the color well
  if (NSPointInRect(localPoint, self.colorWell.frame)) {
    return self.colorWell;
  }

  // Check if the point is in the text field
  if (NSPointInRect(localPoint, self.hexTextField.frame)) {
    return self.hexTextField;
  }

  return [super hitTest:point];
}

- (void)colorWellChanged:(NSColorWell *)sender
{
  NSString *newHex = [DEJColorPlugin hexStringFromColor:sender.color includeAlpha:NO];
  _hexString = newHex;
  self.hexTextField.stringValue = newHex;
  [self.delegate colorEditorView:self didChangeColor:newHex];
}

#pragma mark - NSTextFieldDelegate

- (void)controlTextDidEndEditing:(NSNotification *)notification
{
  NSString *newHex = self.hexTextField.stringValue;

  // Validate and normalize the hex string
  if (![newHex hasPrefix:@"#"]) {
    newHex = [@"#" stringByAppendingString:newHex];
  }

  // Verify it's a valid color
  NSColor *color = [DEJColorPlugin colorFromHexString:newHex];
  if (color) {
    _hexString = newHex;
    self.colorWell.color = color;
    [self.delegate colorEditorView:self didChangeColor:newHex];
  } else {
    // Reset to previous value
    self.hexTextField.stringValue = _hexString ?: @"";
  }
}

@end

#pragma mark - DEJColorPlugin

@interface DEJColorPlugin () <DEJColorEditorViewDelegate>
@property (nonatomic, weak) DEJNode *currentNode;
@end

@implementation DEJColorPlugin

#pragma mark - Class Methods

+ (nullable NSColor *)colorFromHexString:(NSString *)hexString
{
  if (hexString == nil || hexString.length == 0) {
    return nil;
  }

  NSString *hex = hexString;
  if ([hex hasPrefix:@"#"]) {
    hex = [hex substringFromIndex:1];
  }

  if (hex.length != 6 && hex.length != 8) {
    return nil;
  }

  unsigned int r, g, b, a = 255;

  NSScanner *scanner = [NSScanner scannerWithString:hex];
  unsigned int hexValue;
  if (![scanner scanHexInt:&hexValue]) {
    return nil;
  }

  if (hex.length == 6) {
    r = (hexValue >> 16) & 0xFF;
    g = (hexValue >> 8) & 0xFF;
    b = hexValue & 0xFF;
  } else {
    r = (hexValue >> 24) & 0xFF;
    g = (hexValue >> 16) & 0xFF;
    b = (hexValue >> 8) & 0xFF;
    a = hexValue & 0xFF;
  }

  return [NSColor colorWithSRGBRed:r / 255.0 green:g / 255.0 blue:b / 255.0 alpha:a / 255.0];
}

+ (NSString *)hexStringFromColor:(NSColor *)color includeAlpha:(BOOL)includeAlpha
{
  NSColor *rgbColor = [color colorUsingColorSpace:[NSColorSpace sRGBColorSpace]];
  if (rgbColor == nil) {
    rgbColor = color;
  }

  CGFloat r, g, b, a;
  r = g = b = a = 0;
  [rgbColor getRed:&r green:&g blue:&b alpha:&a];

  int ri = static_cast<int>(r * 255.0 + 0.5);
  int gi = static_cast<int>(g * 255.0 + 0.5);
  int bi = static_cast<int>(b * 255.0 + 0.5);
  int ai = static_cast<int>(a * 255.0 + 0.5);

  if (includeAlpha && ai < 255) {
    return [NSString stringWithFormat:@"#%02X%02X%02X%02X", ri, gi, bi, ai];
  } else {
    return [NSString stringWithFormat:@"#%02X%02X%02X", ri, gi, bi];
  }
}

#pragma mark - DEJTypePlugin Protocol

- (NSString *)pluginIdentifier
{
  return @"com.meta.visualjsoneditor.color";
}

- (NSString *)typeName
{
  return @"Color";
}

- (NSInteger)underlyingJsonType
{
  return DEJNodeTypeString;
}

- (BOOL)canHandleValue:(id)value
{
  if (![value isKindOfClass:[NSString class]]) {
    return NO;
  }

  NSString *string = (NSString *)value;
  if (![string hasPrefix:@"#"]) {
    return NO;
  }

  NSString *hex = [string substringFromIndex:1];
  if (hex.length != 6 && hex.length != 8) {
    return NO;
  }

  // Verify all characters are hex digits
  NSCharacterSet *hexChars = [NSCharacterSet characterSetWithCharactersInString:@"0123456789ABCDEFabcdef"];
  NSCharacterSet *inputChars = [NSCharacterSet characterSetWithCharactersInString:hex];
  return [hexChars isSupersetOfSet:inputChars];
}

- (nullable NSView *)editorViewForNode:(DEJNode *)node
{
  self.currentNode = node;

  DEJColorEditorView *editorView = [[DEJColorEditorView alloc] initWithFrame:NSMakeRect(0, 0, 110, 22)];
  editorView.delegate = self;
  editorView.hexString = node.value;
  return editorView;
}

- (id)defaultValue
{
  return @"#000000";
}

- (nullable id)parseFromString:(NSString *)string
{
  NSString *hex = string;
  if (![hex hasPrefix:@"#"]) {
    hex = [@"#" stringByAppendingString:hex];
  }

  if ([self canHandleValue:hex]) {
    return [hex uppercaseString];
  }
  return nil;
}

- (NSString *)stringFromValue:(id)value
{
  return value;
}

- (NSString *)displayStringForValue:(id)value
{
  return value;
}

- (nullable NSString *)typeIconSymbolName
{
  return @"paintpalette.fill";
}

- (nullable NSString *)validationErrorForValue:(id)value
{
  if ([self canHandleValue:value]) {
    return nil;
  }
  return @"Invalid hex color format. Use #RRGGBB or #RRGGBBAA.";
}

#pragma mark - DEJColorEditorViewDelegate

- (void)colorEditorView:(NSView *)view didChangeColor:(NSString *)hexString
{
  if (self.currentNode != nil) {
    self.currentNode.value = hexString;
  }
}

@end
