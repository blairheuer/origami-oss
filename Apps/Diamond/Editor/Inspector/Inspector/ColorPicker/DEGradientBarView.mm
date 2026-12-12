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

#import "DEGradientBarView.h"

#import <algorithm>

#import <QuartzCore/QuartzCore.h>

#import <OrigamiStyles/NSColor+DEColors.h>

#import "DEInspectorColorPalette.h"

using namespace diamond::engine;
using namespace diamond::inspector;

static const CGFloat kBarHeight = 16.0;
static const CGFloat kHandleSize = 28.0;
static const CGFloat kHandleBorderWidth = 5.0;
static const CGFloat kHandleInnerSize = kHandleSize - 2 * kHandleBorderWidth;
static const CGFloat kArrowHeight = 6.0;
static const CGFloat kArrowWidth = 10.0;
static const CGFloat kHandleBarOverlap = 10.0;
static const CGFloat kHitTestMargin = 4.0;
static const CGFloat kHorizontalPadding = 16.0;

@implementation DEGradientBarView {
  CAGradientLayer *_gradientLayer;
  GradientColor _gradientColor;
  NSInteger _draggingStopIndex;

  CGFloat _effectiveWidth;
  CGFloat _barY;
}

- (instancetype)initWithFrame:(NSRect)frameRect
{
  self = [super initWithFrame:frameRect];
  if (!self) {
    return nil;
  }

  self.wantsLayer = YES;
  self.clipsToBounds = NO;

  _gradientLayer = [[CAGradientLayer alloc] init];
  _gradientLayer.cornerRadius = 4.0;
  _gradientLayer.masksToBounds = YES;
  _gradientLayer.borderWidth = 1.0;
  _gradientLayer.borderColor = [NSColor deColorPickerBorder].CGColor;
  _gradientLayer.zPosition = -1; // Draw behind the handles so they render on top
  [self.layer addSublayer:_gradientLayer];

  _selectedStopIndex = 0;
  _draggingStopIndex = -1;

  // Layer-based shadow for stop handles
  self.shadow = [[NSShadow alloc] init];
  self.layer.shadowColor = [NSColor colorWithWhite:0.0 alpha:0.25].CGColor;
  self.layer.shadowOffset = CGSizeMake(0, 1);
  self.layer.shadowRadius = 3.0;
  self.layer.shadowOpacity = 1.0;

  return self;
}

- (void)layout
{
  [super layout];
  _effectiveWidth = self.bounds.size.width - 2 * kHorizontalPadding;
  _barY = self.bounds.size.height - kBarHeight;

  if (_effectiveWidth > 0) {
    _gradientLayer.frame = NSMakeRect(kHorizontalPadding, _barY, _effectiveWidth, kBarHeight);
  }
}

#pragma mark - Coordinate Helpers

- (CGFloat)xForStopPosition:(CGFloat)position
{
  return kHorizontalPadding + position * _effectiveWidth;
}

- (CGFloat)stopPositionForX:(CGFloat)x
{
  return std::clamp((x - kHorizontalPadding) / _effectiveWidth, 0.0, 1.0);
}

- (void)updateWithGradientColor:(const GradientColor &)gradientColor
{
  _gradientColor = gradientColor;
  [self syncGradientLayer];
  [self setNeedsDisplay];
}

- (void)syncGradientLayer
{
  const auto &stops = _gradientColor.gradientStops;
  if (stops.empty()) {
    _gradientLayer.colors = @[];
    _gradientLayer.locations = @[];
    return;
  }

  // Always display as horizontal linear gradient — the bar is just for editing stops
  _gradientLayer.type = kCAGradientLayerAxial;
  _gradientLayer.startPoint = CGPointMake(0, 0.5);
  _gradientLayer.endPoint = CGPointMake(1, 0.5);

  NSMutableArray<NSColor *> *colors = [NSMutableArray arrayWithCapacity:stops.size()];
  NSMutableArray<NSNumber *> *locations = [NSMutableArray arrayWithCapacity:stops.size()];

  for (const auto &stop : stops) {
    NSColor *color = [NSColor colorWithDeviceRed:stop.color.x green:stop.color.y blue:stop.color.z alpha:stop.color.w];
    [colors addObject:(id)color.CGColor];
    [locations addObject:@(stop.position)];
  }

  // Disable implicit animations for immediate updates during drag
  [CATransaction begin];
  [CATransaction setDisableActions:YES];
  _gradientLayer.colors = colors;
  _gradientLayer.locations = locations;
  [CATransaction commit];
}

#pragma mark - Drawing

- (void)drawRect:(NSRect)dirtyRect
{
  [super drawRect:dirtyRect];
  [self drawStopHandles];
}

- (void)drawStopHandles
{
  const auto &stops = _gradientColor.gradientStops;

  for (NSUInteger i = 0; i < stops.size(); i++) {
    const auto &stop = stops[i];
    const CGFloat x = [self xForStopPosition:stop.position];
    const BOOL isSelected = (i == _selectedStopIndex);

    // Draw handle above the bar with downward arrow pointing toward the bar
    const CGFloat halfSize = kHandleSize / 2.0;
    const CGFloat halfArrow = kArrowWidth / 2.0;
    const CGFloat cornerRadius = 5.0;

    // Y positions: arrow points down toward bar, overlapping into it
    const CGFloat arrowTipY = _barY + kHandleBarOverlap;
    const CGFloat arrowBaseY = arrowTipY - kArrowHeight;
    const CGFloat rectBottom = arrowBaseY;
    const CGFloat rectTop = rectBottom - kHandleSize;

    // X positions
    const CGFloat rectLeft = x - halfSize;
    const CGFloat rectRight = x + halfSize;

    // Build the outer path: rounded rect with arrow at bottom
    NSBezierPath *handlePath = [NSBezierPath bezierPath];

    // Start at top-left corner
    [handlePath moveToPoint:NSMakePoint(rectLeft + cornerRadius, rectTop)];
    // Top edge to top-right corner
    [handlePath lineToPoint:NSMakePoint(rectRight - cornerRadius, rectTop)];
    [handlePath appendBezierPathWithArcFromPoint:NSMakePoint(rectRight, rectTop)
                                         toPoint:NSMakePoint(rectRight, rectTop + cornerRadius)
                                          radius:cornerRadius];
    // Right edge down to bottom-right corner
    [handlePath lineToPoint:NSMakePoint(rectRight, rectBottom - cornerRadius)];
    [handlePath appendBezierPathWithArcFromPoint:NSMakePoint(rectRight, rectBottom)
                                         toPoint:NSMakePoint(rectRight - cornerRadius, rectBottom)
                                          radius:cornerRadius];
    // Bottom edge to arrow right side
    [handlePath lineToPoint:NSMakePoint(x + halfArrow, arrowBaseY)];
    // Arrow pointing down
    [handlePath lineToPoint:NSMakePoint(x, arrowTipY)];
    [handlePath lineToPoint:NSMakePoint(x - halfArrow, arrowBaseY)];
    // Bottom edge to bottom-left corner
    [handlePath lineToPoint:NSMakePoint(rectLeft + cornerRadius, rectBottom)];
    [handlePath appendBezierPathWithArcFromPoint:NSMakePoint(rectLeft, rectBottom)
                                         toPoint:NSMakePoint(rectLeft, rectBottom - cornerRadius)
                                          radius:cornerRadius];
    // Left edge up to top-left corner
    [handlePath lineToPoint:NSMakePoint(rectLeft, rectTop + cornerRadius)];
    [handlePath appendBezierPathWithArcFromPoint:NSMakePoint(rectLeft, rectTop)
                                         toPoint:NSMakePoint(rectLeft + cornerRadius, rectTop)
                                          radius:cornerRadius];
    [handlePath closePath];

    // Fill outer shape
    if (isSelected) {
      [[NSColor controlAccentColor] setFill];
    } else {
      [[NSColor deFormViewBackground] setFill];
    }
    [handlePath fill];

    // Draw inner color square
    const CGFloat innerCornerRadius = 4.0;
    NSRect innerRect =
      NSMakeRect(x - kHandleInnerSize / 2.0, rectTop + kHandleBorderWidth, kHandleInnerSize, kHandleInnerSize);
    NSBezierPath *innerPath = [NSBezierPath bezierPathWithRoundedRect:innerRect
                                                              xRadius:innerCornerRadius
                                                              yRadius:innerCornerRadius];

    // Draw checkerboard behind the color swatch so transparent swatches are still visible.
    [NSGraphicsContext saveGraphicsState];
    [innerPath addClip];

    [[NSColor whiteColor] setFill];
    NSRectFill(innerRect);

    [palette::checkerboard() setFill];
    const CGFloat tileSize = 4.0;
    for (CGFloat row = 0; row * tileSize < NSHeight(innerRect); row++) {
      for (CGFloat col = 0; col * tileSize < NSWidth(innerRect); col++) {
        if ((static_cast<int>(row) + static_cast<int>(col)) % 2 == 0) {
          NSRectFill(
            NSMakeRect(NSMinX(innerRect) + col * tileSize, NSMinY(innerRect) + row * tileSize, tileSize, tileSize));
        }
      }
    }

    [NSGraphicsContext restoreGraphicsState];

    NSColor *stopColor = [NSColor colorWithDeviceRed:stop.color.x
                                               green:stop.color.y
                                                blue:stop.color.z
                                               alpha:stop.color.w];
    [stopColor setFill];
    [innerPath fill];

    // Light gray outline around inner color square
    [[NSColor deColorPickerBorder] setStroke];
    innerPath.lineWidth = 0.5;
    [innerPath stroke];
  }
}

#pragma mark - Mouse Events

- (NSInteger)stopIndexAtPoint:(NSPoint)point
{
  const auto &stops = _gradientColor.gradientStops;

  if (point.y > _barY + kHandleBarOverlap + kHitTestMargin) {
    return -1;
  }

  for (NSUInteger i = 0; i < stops.size(); i++) {
    const CGFloat stopX = [self xForStopPosition:stops[i].position];
    if (std::abs(point.x - stopX) <= kHandleSize / 2.0 + kHitTestMargin) {
      return static_cast<NSInteger>(i);
    }
  }
  return -1;
}

- (void)mouseDown:(NSEvent *)event
{
  NSPoint point = [self convertPoint:event.locationInWindow fromView:nil];
  NSInteger index = [self stopIndexAtPoint:point];

  if (index >= 0) {
    _selectedStopIndex = static_cast<NSUInteger>(index);
    _draggingStopIndex = index;
    [_delegate gradientBarView:self didClickOnStopAtIndex:_selectedStopIndex];
    [self setNeedsDisplay];
  } else if (point.y >= _barY) {
    CGFloat position = [self stopPositionForX:point.x];
    [_delegate gradientBarView:self didAddStopAtPosition:position];
  }
}

- (void)mouseDragged:(NSEvent *)event
{
  if (_draggingStopIndex < 0) {
    return;
  }

  NSPoint point = [self convertPoint:event.locationInWindow fromView:nil];
  CGFloat position = [self stopPositionForX:point.x];
  // Use _selectedStopIndex rather than _draggingStopIndex so when the
  // editor re-sorts stops and updates selectedStopIndex, subsequent drag
  // events reference the correct stop.
  [_delegate gradientBarView:self didDragStopAtIndex:_selectedStopIndex toPosition:position];
}

- (void)mouseUp:(NSEvent *)event
{
  _draggingStopIndex = -1;
}

@end
