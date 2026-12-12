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

#import "DEExtendableTextField.h"

#import <DEReportObjC/DEReportObjC.h>
#import <DesktopUIUtils/NSView+DEAdditions.h>
#import <OrigamiStyles/DEColor.h>
#import <DiamondPreferences/DEPreferences.h>
#import <Utils/DESafeAccess.h>
#import <ViewUtils/DEImageView.h>

const CGFloat kDETextFieldExtendedAndEditingTextInsetRightValue = 1;
const CGFloat kDETextFieldExtendedTextInsetRightValue = 4;

@implementation DEExtendableTextFieldCell

- (NSEdgeInsets)getRectEdgeInsets
{
  NSEdgeInsets rectInsets = DETextFieldInsets;
  if (self.isExtended) {
    if ([super isEditing]) {
      rectInsets.right = kDETextFieldExtendedAndEditingTextInsetRightValue;
    } else {
      rectInsets.right = kDETextFieldExtendedTextInsetRightValue;
    }
  }

  return rectInsets;
}

- (NSRect)drawingRectForBounds:(NSRect)rect
{
  NSRect drawingRect = [super drawingRectForBounds:rect];

  if (self.centersVertically) {
    NSSize textSize = [self cellSizeForBounds:rect];
    CGFloat heightDelta = drawingRect.size.height - textSize.height;
    if (heightDelta > 0) {
      drawingRect.origin.y += heightDelta / 2;
      drawingRect.size.height -= heightDelta / 2;
    }
  }

  return drawingRect;
}

@end

#pragma mark - DEExtendableTextField

const CGFloat kDETextFieldCornerRadiusConstant = 4;
const CGFloat kDETextFieldTruncationImageViewWidthConstant = 8;

const CGFloat kDETextFieldShadowHorizontalOffset = -1.4625;
const CGFloat kDETextFieldShadowBlurRadius = 2.75;

const CGFloat kDETextFieldSolidLineColorWithWhiteAlphaFloatValue = 0.25;
const CGFloat kDETextFieldSolidLineWidthConstant = 0.475;
const CGFloat kDETextFieldSolidLineVerticalOffsetMultiplerValue = 0.1;
const CGFloat kDETextFieldSolidLineGradientRadiusMultiplerValue = 0.49;

@implementation DEExtendableTextField {
  DEImageView *_textTruncationImageView;
}

- (void)setFrame:(NSRect)frame
{
  [super setFrame:frame];
  [self _updateTextTruncationImageView];
}

- (void)setUseShadowTruncation:(BOOL)useShadowTruncation
{
  _useShadowTruncation = useShadowTruncation;
  if (!DEPreferences.patchGraphAppearanceHacks) {
    if (useShadowTruncation && !_textTruncationImageView) {
      [self _setUpTextTruncationViewWithContainerFrame:self.bounds];
    } else if (_textTruncationImageView) {
      _textTruncationImageView = nil;
    }
  }
  [self _updateTextTruncationImageView];
}

- (void)_setUpTextTruncationViewWithContainerFrame:(CGRect)containerFrame
{
  if (DEPreferences.patchGraphAppearanceHacks) {
    return;
  }
  const CGFloat xPosition = containerFrame.size.width - kDETextFieldTruncationImageViewWidthConstant;
  const CGRect truncationImageViewRect = {{xPosition, 0},
                                          {kDETextFieldTruncationImageViewWidthConstant, containerFrame.size.height}};
  _textTruncationImageView = [[DEImageView alloc] initWithFrame:truncationImageViewRect];
  _textTruncationImageView.userInteractionEnabled = NO;
  _textTruncationImageView.hidden = YES;
  _textTruncationImageView.autoresizingMask = NSViewMinXMargin | NSViewHeightSizable;
  [self addSubview:_textTruncationImageView];
}

- (void)layout
{
  [super layout];

  if (self.useShadowTruncation) {
    if (!DEPreferences.patchGraphAppearanceHacks && _textTruncationImageView.image == nil) {
      const CGFloat height = self.bounds.size.height;
      _textTruncationImageView.image = [self.class _pocketShadowImageForHeight:height
                                                    textTruncationFadeoutColor:_textTruncationFadeoutColor
                                                     textTruncationShadowColor:_textTruncationShadowColor];
      [self _updateTextTruncationImageView];
    }
  }
}

- (void)setStringValue:(NSString *)stringValue
{
  // Nil strings can crash here so ensure we have a default fallback
  [super setStringValue:stringValue ?: @""];
  if (![self _isEditing]) {
    [self _updateTextTruncationImageView];
  }
}

- (void)mouseEntered:(NSEvent *)event
{
  [super mouseEntered:event];
  [self _updateTextTruncationImageView];
  [self setNeedsLayout];
}

- (void)mouseExited:(NSEvent *)event
{
  [super mouseExited:event];
  [self _updateTextTruncationImageView];
  [self setNeedsLayout];
}

+ (Class)cellClass
{
  return [DEExtendableTextFieldCell class];
}

- (DEExtendableTextFieldCell *)cell
{
  NSCell *cell = [super cell];
  if (!cell) {
    return nil;
  }
  DEExtendableTextFieldCell *textCell = DESafeCastToClass(cell, DEExtendableTextFieldCell);
  DEReportMustFixIfNil(textCell, @"DETextField's text cell was not a DETextFieldCell");
  return textCell;
}

#pragma mark - Editing / First Responder

- (BOOL)_isEditing
{
  DEExtendableTextFieldCell *textCell = [self cell];
  return [textCell isEditing];
}

- (BOOL)startEditing
{
  BOOL canBecomeFirstResponder = [super acceptsFirstResponder];

  if (canBecomeFirstResponder) {
    // This needs to be called before it becomes the first responder
    // It seems setting the lineBreakMode within becomeFirstResponder
    // doesn't change anything
    [self.cell setLineBreakMode:NSLineBreakByTruncatingTail];
    [self.window makeFirstResponder:self];
  }

  return canBecomeFirstResponder;
}

- (void)stopEditing
{
  if ([self _isEditing]) {
    NSLineBreakMode lineBreakMode = [self _textOverflowsFrame] ? NSLineBreakByClipping : NSLineBreakByTruncatingTail;
    [self.cell setLineBreakMode:lineBreakMode];
    [self.window makeFirstResponder:nil];
  }
}

- (BOOL)_textOverflowsFrame
{
  return self.cell.cellSize.width > self.bounds.size.width;
}

- (BOOL)becomeFirstResponder
{
  if (![super becomeFirstResponder]) {
    return NO;
  }

  [self _updateTextTruncationImageView];

  return YES;
}

#pragma mark Truncation Shadow

- (void)setTextTruncationFadeoutColor:(NSColor *)textTruncationFadeoutColor
{
  _textTruncationFadeoutColor = textTruncationFadeoutColor;
  [self setNeedsLayout:YES];
}

- (void)setExtended:(BOOL)extended
{
  DSetterReturnIfSameValue(_extended, extended);

  _extended = extended;

  const CGFloat originalXPosition = self.bounds.size.width - kDETextFieldTruncationImageViewWidthConstant;
  CGFloat newXPosition = 0;
  if (extended && !deColorEnabled()) {
    // When extended, place the truncation image slightly to the left of its original position
    // to account for corner radius and the text inset
    newXPosition = originalXPosition - (kDETextFieldExtendedTextInsetRightValue / 2);
  } else {
    // Otherwise, use original position
    newXPosition = originalXPosition;
  }
  if (!DEPreferences.patchGraphAppearanceHacks) {
    const CGPoint newOriginForTruncationView = {.x = newXPosition, .y = _textTruncationImageView.frame.origin.y};
    [_textTruncationImageView setFrameOrigin:newOriginForTruncationView];
  }

  DEExtendableTextFieldCell *textCell = [self cell];
  [textCell setExtended:extended];

  [self _updateTextTruncationImageView];
}

- (void)setCentersVertically:(BOOL)centersVertically
{
  _centersVertically = centersVertically;
  DEExtendableTextFieldCell *textCell = [self cell];
  [textCell setCentersVertically:centersVertically];
  [self setNeedsDisplay:YES];
}

- (void)_updateTextTruncationImageView
{
  // Avoid adjusting instances that do not use truncation.
  if (!self.useShadowTruncation) {
    // No shadow image, but still toggle line break mode so non-editing display
    // clips silently rather than showing an ellipsis (the truncating-tail mode
    // is still needed while editing so the cursor updates correctly).
    NSLineBreakMode const mode = [self _isEditing] ? NSLineBreakByTruncatingTail : NSLineBreakByClipping;
    [self.cell setLineBreakMode:mode];
    return;
  }

  // When the truncation image is displayed, the lineBreak mode is set
  // to NSLineBreakByClipping to give the illusion of a "tunnel-shadow"
  // It's meant to convey to the user that there is more text, but its too long
  // to be displayed
  // However, NSLineBreakByClipping also prevents the textfield cursor from
  // updating while typing.
  // So we need to set the lineBreak mode back to NSLineBreakByTruncatingTail
  // when the truncation image is hidden (i.e. when the textfield is in focus)

  NSLineBreakMode lineBreakMode = NSLineBreakByTruncatingTail;
  BOOL showShadow = NO;
  CGFloat cornerRadius = kDETextFieldCornerRadiusConstant;

  if (![self _isEditing]) {
    // In any case, set the line break mode to default
    lineBreakMode = NSLineBreakByClipping;

    BOOL textOverflowsFrame = [self _textOverflowsFrame];

    if (self.isExtended) {
      showShadow = textOverflowsFrame;
      cornerRadius = 0;
    } else if (super.hover) {
      // If hovering, but not editing or extended, hide the truncation view but make the corners rounded
      cornerRadius = kDETextFieldCornerRadiusConstant;
      showShadow = NO;
    } else if (textOverflowsFrame) {
      // Not editing, extended or hovering, but text overflows its bounds. Show truncation view
      showShadow = YES;
      cornerRadius = 0;
    }
  }

  // Just always have rounded corners when using new colors.
  if (deColorEnabled()) {
    cornerRadius = kDETextFieldCornerRadiusConstant;
  }

  // Now, set all three properties. We always set them every time
  if (!DEPreferences.patchGraphAppearanceHacks) {
    _textTruncationImageView.hidden = !showShadow;
  }
  [self.cell setLineBreakMode:lineBreakMode];
  self.layer.cornerRadius = cornerRadius;
}

+ (nullable NSImage *)_pocketShadowImageForHeight:(CGFloat)height
                       textTruncationFadeoutColor:(NSColor *)textTruncationFadeoutColor
                        textTruncationShadowColor:(NSColor *)textTruncationShadowColor
{
  const NSSize imageSize = {kDETextFieldTruncationImageViewWidthConstant, height};

  return [NSImage imageWithSize:imageSize
                        flipped:NO
                 drawingHandler:^BOOL(NSRect destinationRect) {
                   [self.class _drawShadowPathWithDestinationRect:destinationRect
                                        textTruncationShadowColor:textTruncationShadowColor];
                   [self.class _drawSolidLineWithRadialGradientWithDestinationRect:destinationRect
                                                        textTruncationFadeoutColor:textTruncationFadeoutColor];
                   return YES;
                 }];
}

+ (void)_drawShadowPathWithDestinationRect:(CGRect)destinationRect
                 textTruncationShadowColor:(NSColor *)textTruncationShadowColor
{
  // Create a square vertically-centered, but offset horizontally so its out-of-bounds
  const CGFloat shadowSizeDimension = destinationRect.size.height * 0.415;
  const CGFloat shadowHorizontalOffset = destinationRect.size.width + kDETextFieldSolidLineWidthConstant;
  const CGFloat shadowVerticalOffset = ((destinationRect.size.height - shadowSizeDimension) / 2);
  const NSRect shadowViewRect = {{shadowHorizontalOffset, shadowVerticalOffset},
                                 {shadowSizeDimension, shadowSizeDimension}};

  // Then add a shadow to this square that "leaks" back into the bounds
  CGContextRef context = [NSGraphicsContext currentContext].CGContext;
  CGContextSaveGState(context);

  const CGSize shadowOffset = {kDETextFieldShadowHorizontalOffset, 0};

  CGContextSetShadowWithColor(context, shadowOffset, kDETextFieldShadowBlurRadius, textTruncationShadowColor.CGColor);
  CGContextFillRect(context, shadowViewRect);

  CGContextRestoreGState(context);
}

+ (void)_drawSolidLineWithRadialGradientWithDestinationRect:(CGRect)destinationRect
                                 textTruncationFadeoutColor:(NSColor *)textTruncationFadeoutColor
{
  CGContextRef context = [NSGraphicsContext currentContext].CGContext;
  CGContextSaveGState(context);

  // This NSRect will create a solid thin line pinned to the right edge
  const CGFloat solidLineHorizontalOffset = destinationRect.size.width - kDETextFieldSolidLineWidthConstant;
  const CGFloat solidLineVerticalOffset =
    destinationRect.size.height * kDETextFieldSolidLineVerticalOffsetMultiplerValue;
  const CGFloat solidLineHeight = (destinationRect.size.height - (solidLineVerticalOffset * 2));
  const NSRect solidLineRect = {{solidLineHorizontalOffset, solidLineVerticalOffset},
                                {kDETextFieldSolidLineWidthConstant, solidLineHeight}};

  // First, draw a solid line with the same color as the background
  // This allows us to "clip" the underlying shadow
  CGContextSetFillColorWithColor(context, textTruncationFadeoutColor.CGColor);
  CGContextFillRect(context, solidLineRect);
  if (!CGContextIsPathEmpty(context)) {
    CGContextClip(context);
  }
  CGContextDrawPath(context, kCGPathFillStroke);
  CGContextRestoreGState(context);

  // Then, draw another line for the radial gradient
  // to give the illusion that the solid line is fading out in the edges
  CGContextAddRect(context, solidLineRect);
  if (!CGContextIsPathEmpty(context)) {
    CGContextClip(context);
  }
  NSColor *solidLineColor = [NSColor colorWithWhite:1.0 alpha:kDETextFieldSolidLineColorWithWhiteAlphaFloatValue];

  NSArray *gradientColors = @[ (id)solidLineColor.CGColor, (id)solidLineColor.CGColor, (id)NSColor.clearColor.CGColor ];
  CGColorSpaceRef baseSpace = CGColorSpaceCreateDeviceRGB();
  CGFloat locations[] = {0.0, 0.475, 1.0};
  CGGradientRef gradient = CGGradientCreateWithColors(baseSpace, (__bridge CFArrayRef)gradientColors, locations);
  CGColorSpaceRelease(baseSpace);

  const CGPoint center = CGPointMake(CGRectGetMidX(solidLineRect), CGRectGetMidY(solidLineRect));
  const CGFloat gradientRadius = solidLineRect.size.height * kDETextFieldSolidLineGradientRadiusMultiplerValue;
  CGContextDrawRadialGradient(context, gradient, center, 0, center, gradientRadius, 0);
  CGGradientRelease(gradient);

  CGContextDrawPath(context, kCGPathFillStroke);
  CGContextRestoreGState(context);
}

@end
