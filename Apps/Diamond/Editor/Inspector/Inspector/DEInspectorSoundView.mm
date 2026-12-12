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

#import "DEInspectorSoundView.h"

#import <DesktopUIUtils/NSImage+Color.h>
#import <Utils/DSetterDefines.h>
#import <ViewUtils/DEGraphicsUtils.h>
#import <ViewUtils/NSTextField+DEAdditions.h>
#import <ViewUtils/NSView+BackingScaleFactor.h>

#import "DEHairlineBorderView.h"

@implementation DEInspectorSoundView {
  DEHairlineBorderView *_background;
  NSImageView *_imageView;
  NSImage *_image;
  NSTextField *_label;
}

- (instancetype)initWithFrame:(CGRect)frame
{
  self = [super initWithFrame:frame];
  if (!self) {
    return nil;
  }

  _background = [[DEHairlineBorderView alloc] initWithFrame:CGRectZero];
  _background.cornerRadius = 2;
  [self addSubview:_background];

  _image = [NSImage imageNamed:@"glyph-music"];

  _imageView = [[NSImageView alloc] initWithFrame:CGRectZero];
  [self addSubview:_imageView];

  _label = [[NSTextField alloc] initWithFrame:CGRectZero];
  _label.editable = NO;
  _label.selectable = NO;
  _label.bordered = NO;
  _label.drawsBackground = NO;
  _label.font = [NSFont systemFontOfSize:11 weight:NSFontWeightRegular];
  _label.lineBreakMode = NSLineBreakByTruncatingTail;
  _label.stringValue = @"";
  [self addSubview:_label];

  return self;
}

#pragma mark - Properties

- (void)setMixed:(BOOL)mixed
{
  _mixed = mixed;
  [self _updateLabel];
}

- (void)setTitle:(NSString *)title
{
  _title = [title copy];
  [self _updateLabel];
}

- (void)_updateLabel
{
  if (_mixed) {
    _label.stringValue = NSLocalizedString(@"\u2026", @"The title to show when the button is in a mixed state");
    _label.toolTip = nil;
  } else if (_title != nil) {
    _label.stringValue = [_title copy];
    _label.toolTip = _label.stringValue;
  } else {
    _label.stringValue = @"";
    _label.toolTip = nil;
  }
  [self setNeedsLayout:YES];
}

- (void)setTitleColor:(NSColor *)titleColor
{
  _label.textColor = titleColor;
}

- (NSColor *)titleColor
{
  return _label.textColor;
}

- (void)setTintColor:(NSColor *)tintColor
{
  DSetterReturnIfEqualObjects(_tintColor, tintColor);
  _tintColor = [tintColor copy];
  [self setNeedsDisplay:YES];
}

- (void)setBackgroundColor:(NSColor *)backgroundColor
{
  _background.backgroundColor = backgroundColor;
}

- (NSColor *)backgroundColor
{
  return _background.backgroundColor;
}

- (void)setBorderColor:(NSColor *)borderColor
{
  _background.borderColor = borderColor;
}

- (NSColor *)borderColor
{
  return _background.borderColor;
}

#pragma mark - Layout & Display

- (const origami::ui::core::SizeConstraints)sizeConstraints
{
  return {.width = {44, INFINITY}, .height = 22};
}

- (BOOL)wantsLayoutOnBackingScaleFactorChange
{
  return YES;
}

- (void)layout
{
  [super layout];

  const CGRect bounds = self.bounds;
  _background.frame = bounds;

  const CGFloat scale = self.de_backingScaleFactor;
  const CGRect contentRect = CGRectInset(bounds, 5, 0);

  const CGSize imageSize = _image.size;
  _imageView.frame = {
    .origin = {.x = CGRectGetMinX(contentRect),
               .y = roundToPixelGrid(CGRectGetMidY(contentRect) - (imageSize.height / 2), scale)},
    .size = imageSize,
  };

  const CGSize labelSize = [_label de_sizeThatFits:CGSizeZero];
  const CGFloat labelX = CGRectGetMaxX(_imageView.frame) + 4;
  _label.frame = {
    .origin = {.x = labelX, .y = roundToPixelGrid(CGRectGetMidY(contentRect) - (labelSize.height) / 2, scale)},
    .size = {.width = CGRectGetMaxX(contentRect) - labelX, .height = labelSize.height},
  };
}

- (void)updateLayer
{
  [super updateLayer];
  _imageView.image = [_image tintWithColor:_tintColor];
}

#pragma mark - Focus Rings

- (NSRect)focusRingMaskBounds
{
  return self.bounds;
}

- (void)drawFocusRingMask
{
  [[NSBezierPath bezierPathWithRoundedRect:self.focusRingMaskBounds xRadius:2 yRadius:2] fill];
}

#pragma mark - Event Handling

- (BOOL)acceptsFirstResponder
{
  return YES;
}

- (void)keyDown:(NSEvent *)event
{
  if (!self.enabled) {
    [super keyDown:event];
    return;
  }

  if ([[event charactersIgnoringModifiers] isEqualToString:@" "]) {
    // HACK:
    [self sendActionsForControlEvent:DEControlEventValueChanged];
  } else {
    [self interpretKeyEvents:@[ event ]];
  }
}

/**
 -[NSResponder doCommandBySelector:] sends unimplemented selectors up the responder chain. This is not what we want.
 Similar to NSTextField/NSTextView, if we don't handle the selector we beep.
 */
- (void)doCommandBySelector:(SEL)selector
{
  if ([self respondsToSelector:selector]) {
    [super doCommandBySelector:selector];
  } else {
    NSBeep();
  }
}

- (void)cancelOperation:(id)sender
{
  [self.window makeFirstResponder:nil];
}

- (void)deleteBackward:(id)sender
{
  [self sendActionsForControlEvent:DEControlEventKeyDown];
}

- (void)deleteForward:(id)sender
{
  [self sendActionsForControlEvent:DEControlEventKeyDown];
}

- (void)insertTab:(id)sender
{
  [self.window selectNextKeyView:self];
}

- (void)insertBacktab:(id)sender
{
  [self.window selectPreviousKeyView:self];
}

#pragma mark - Drag & Drop

- (NSDragOperation)draggingEntered:(id<NSDraggingInfo>)sender
{
  return _delegate ? [_delegate dragOperatorForSoundView:self] : NSDragOperationNone;
}

- (BOOL)performDragOperation:(id<NSDraggingInfo>)sender
{
  return [_delegate soundView:self onPerformDragOperation:sender];
}

@end
