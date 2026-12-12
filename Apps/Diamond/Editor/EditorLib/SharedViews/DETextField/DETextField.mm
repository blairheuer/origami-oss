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

#import "DETextField.h"

#import <Common/DPlatformDefines.h>
#import <DEReportObjC/DEReportObjC.h>
#import <DesktopUIUtils/NSView+DEAdditions.h>
#import <OrigamiStyles/NSColor+DEColors.h>
#import <Utils/DESafeAccess.h>

#import "NSView+FirstResponder.h"

#pragma mark - Custom Cell

NSEdgeInsets DETextFieldInsets = {.left = 1, .right = 1, .top = 1, .bottom = 1};

@implementation DETextFieldCell

- (NSEdgeInsets)getRectEdgeInsets
{
  if (const auto *textField = DESafeCastToClass(self.controlView, DETextField)) {
    return textField.overrideEdgeInsets;
  }
  return DETextFieldInsets;
}

- (CGRect)_rectWithEdgeInsets:(CGRect)rect
{
  const NSEdgeInsets rectInsets = [self getRectEdgeInsets];
  return DEEdgeInsetsInsetRect(rect, rectInsets);
}

- (void)selectWithFrame:(NSRect)rect
                 inView:(NSView *)controlView
                 editor:(NSText *)textObj
               delegate:(id)delegate
                  start:(NSInteger)selStart
                 length:(NSInteger)selLength
{
  return [super selectWithFrame:[self _rectWithEdgeInsets:rect]
                         inView:controlView
                         editor:textObj
                       delegate:delegate
                          start:selStart
                         length:selLength];
}

- (NSRect)drawingRectForBounds:(NSRect)rect
{
  return [super drawingRectForBounds:[self _rectWithEdgeInsets:rect]];
}

- (BOOL)isEditing
{
  if (auto *controlView = [self controlView]) {
    NSTextField *textField = DESafeCastToClass(controlView, NSTextField);
    if ([textField currentEditor]) {
      return YES;
    }
    BOOL controlViewIsFirstResponder = [controlView de_isFirstResponder];
    BOOL windowIsKeyWindow = [[controlView window] isKeyWindow];

    return controlViewIsFirstResponder && windowIsKeyWindow;
  }
  return NO;
}

@end

#pragma mark - DETextField

@interface DETextField () <NSTextFieldDelegate>
@property (readwrite, assign) BOOL hover;
@end

@implementation DETextField {
  NSColor *_backgroundColor;
}

- (instancetype)initWithFrame:(CGRect)frameRect
{
  self = [super initWithFrame:frameRect];
  if (!self) {
    return nil;
  }

  self.clipsToBounds = NO;
  self.wantsLayer = YES;
  self.layer.masksToBounds = NO;
  self.delegate = self;
  self.drawsBackground = NO;
  self.drawsCustomFocusRing = NO;

  self.focusRingType = NSFocusRingTypeDefault;

  _editingForegroundColor = [NSColor blackColor];

  self.overrideEdgeInsets = DETextFieldInsets;
  [self.cell setLineBreakMode:NSLineBreakByTruncatingTail];

  return self;
}

+ (Class)cellClass
{
  return [DETextFieldCell class];
}

- (DETextFieldCell *)cell
{
  NSCell *cell = [super cell];
  if (!cell) {
    return nil;
  }
  DETextFieldCell *textCell = DESafeCastToClass(cell, DETextFieldCell);
  DEReportMustFixIfNil(textCell, @"DETextField's text cell was not a DETextFieldCell");
  return textCell;
}

- (BOOL)wantsUpdateLayer
{
  return YES;
}

- (void)updateLayer
{
  [super updateLayer];
  self.layer.backgroundColor = self.currentBackgroundColor.CGColor;
  self.textColor = [self currentForegroundColor];
}

- (NSView *)hitTest:(NSPoint)aPoint
{
  return self.enabled ? [super hitTest:aPoint] : nil;
}

// Tracking areas end up being expensive for us, so use this mechanism instead
- (BOOL)wantsLightweightMouseEnteredExitedEvents
{
  return YES;
}

- (BOOL)_shownAsEditing
{
  return [self _isEditing] || _editingAppearance;
}

- (void)resetCursorRects
{
  if (self.cursor) {
    [self addCursorRect:self.bounds cursor:self.cursor.cursor];
  }
}

- (void)mouseEntered:(NSEvent *)theEvent
{
  _hover = YES;
  [self setNeedsDisplay];
}

- (void)mouseExited:(NSEvent *)theEvent
{
  _hover = NO;
  [self setNeedsDisplay];
}

- (void)setEditingAppearance:(BOOL)editingAppearance
{
  DSetterReturnIfSameValue(_editingAppearance, editingAppearance);
  _editingAppearance = editingAppearance;
  [self setNeedsDisplay];
}

- (void)setSingleLineMode:(BOOL)singleLineMode
{
  DSetterReturnIfSameValue(_singleLineMode, singleLineMode);

  _singleLineMode = singleLineMode;

  [self.cell setUsesSingleLineMode:singleLineMode];
}

- (void)setForegroundColor:(NSColor *)foregroundColor
{
  DSetterReturnIfEqualObjects(_foregroundColor, foregroundColor);
  _foregroundColor = foregroundColor;
  [self setNeedsDisplay];
}

- (void)setEditingForegroundColor:(NSColor *)editingForegroundColor
{
  DSetterReturnIfEqualObjects(_editingForegroundColor, editingForegroundColor);
  _editingForegroundColor = editingForegroundColor;
  [self setNeedsDisplay];
}

- (void)setHoverForegroundColor:(NSColor *)hoverForegroundColor
{
  DSetterReturnIfEqualObjects(_hoverForegroundColor, hoverForegroundColor);
  _hoverForegroundColor = hoverForegroundColor;
  [self setNeedsDisplay];
}

- (void)setBackgroundColor:(NSColor *)backgroundColor
{
  DSetterReturnIfEqualObjects(_backgroundColor, backgroundColor);
  _backgroundColor = backgroundColor;
  [self setNeedsDisplay];
}

- (void)setEditingBackgroundColor:(NSColor *)editingBackgroundColor
{
  DSetterReturnIfEqualObjects(_editingBackgroundColor, editingBackgroundColor);
  _editingBackgroundColor = editingBackgroundColor;
  [self setNeedsDisplay];
}

- (void)setHoverBackgroundColor:(NSColor *)hoverBackgroundColor
{
  DSetterReturnIfEqualObjects(_hoverBackgroundColor, hoverBackgroundColor);
  _hoverBackgroundColor = hoverBackgroundColor;
  [self setNeedsDisplay];
}

- (NSColor *)currentForegroundColor
{
  NSColor *currentForegroundColor;
  if ([self _shownAsEditing]) {
    currentForegroundColor = _editingForegroundColor ?: _foregroundColor;
  } else if (_hover && self.enabled) {
    currentForegroundColor = _hoverForegroundColor ?: _foregroundColor;
  } else {
    currentForegroundColor = _foregroundColor;
  }

  currentForegroundColor = currentForegroundColor ?: [NSColor blackColor];
  return currentForegroundColor;
}

- (NSColor *)currentBackgroundColor
{
  if ([self _shownAsEditing]) {
    return _editingBackgroundColor ?: _backgroundColor;
  } else if (_hover && self.enabled) {
    return _hoverBackgroundColor ?: _backgroundColor;
  } else {
    return _backgroundColor;
  }
}

- (BOOL)_isEditing
{
  DETextFieldCell *textCell = [self cell];
  return [textCell isEditing];
}

- (BOOL)becomeFirstResponder
{
  if (![super becomeFirstResponder]) {
    return NO;
  }

  [self _syncTextColorToInsertionPointColor];

  // Select the entire text by default
  [self.currentEditor selectAll:nil];

  return YES;
}

- (void)_syncTextColorToInsertionPointColor
{
  // Avoid a weird bug where the insertion pointer is hidden because it is a color that is
  // not visible on the background by syncing it with the text color if we are editing.
  if (NSTextView *textField = DESafeCastToClass(self.currentEditor, NSTextView)) {
    [textField setInsertionPointColor:self.textColor];
  }
}

- (void)layout
{
  [super layout];

  self.textColor = [self currentForegroundColor];

  if (self.drawsCustomFocusRing && self.de_isFirstResponder) {
    // Draws and is the first responder, so set focus ring.
    self.layer.borderColor = [NSColor fbeAccentColor].CGColor;
    self.layer.borderWidth = 2.0;
  } else {
    // Does not draw or is not first responder, so clear focus ring.
    self.layer.borderColor = nil;
    self.layer.borderWidth = 0.0;
  }
}

- (void)setTextColor:(NSColor *)textColor
{
  // Setting this causes updateLayer to be called which in turn tries to set this again.
  // We should prevent setting this if it's the same color to avoid stack overflow
  DSetterReturnIfEqualObjects(self.textColor, textColor);
  [super setTextColor:textColor];

  [self _syncTextColorToInsertionPointColor];

  if (self.attributedStringValue) {
    if (textColor != nil) {
      NSColor *color = textColor;
      NSMutableAttributedString *str =
        [[NSMutableAttributedString alloc] initWithAttributedString:self.attributedStringValue];
      [str addAttribute:NSForegroundColorAttributeName value:color range:NSMakeRange(0, str.length)];
      self.attributedStringValue = [str copy];
    }
  }
}

#pragma mark - Sizing

- (NSSize)sizeThatFits:(NSSize)size
{
  CGSize superSize = [super sizeThatFits:size];
  // Use MIN to ensure we don't go outside of our constraints
  NSEdgeInsets textInsets = DETextFieldInsets;
  DETextFieldCell *textCell = [self cell];
  if (textCell) {
    textInsets = [textCell getRectEdgeInsets];
  }

  return (CGSize) {
    MIN(size.width, superSize.width + textInsets.left + textInsets.right),
    MIN(size.height, superSize.height + textInsets.top + textInsets.bottom),
  };
}

#pragma mark - Getters / Setters

- (void)setDrawsCustomFocusRing:(BOOL)drawsCustomFocusRing
{
  DSetterReturnIfSameValue(_drawsCustomFocusRing, drawsCustomFocusRing);

  _drawsCustomFocusRing = drawsCustomFocusRing;

  [self setNeedsLayout:YES];
}

- (void)setFocusRingType:(NSFocusRingType)focusRingType
{
  [super setFocusRingType:focusRingType];

  // Focus rings are broken when used inside scroll views with text field cells on macOS, so if this text field needs to draw a focus ring, we'll just draw our own.
  self.drawsCustomFocusRing = !(self.focusRingType == NSFocusRingTypeNone);
}

- (void)drawFocusRingMask
{
  // If we're drawing our own focus ring, do nothing for the system call.
  if (self.drawsCustomFocusRing) {
    return;
  }

  [super drawFocusRingMask];
}

- (void)setEnabled:(BOOL)enabled
{
  [super setEnabled:enabled];
  [self setNeedsDisplay];
}

- (void)setEditable:(BOOL)editable
{
  [super setEditable:editable];
  [self setNeedsDisplay];
}

@end
