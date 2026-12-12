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

#import "DEAnchorView.h"

#import <Common/DRCursor.h>
#import <Model/DEValue.h>
#import <Utils/DSetterDefines.h>
#import <ViewUtils/DELayerUtils.h>
#import <ViewUtils/NSView+LightweightMouseEntered.h>

static const CGFloat kAnchorHardcodedSize = 13.0;

@implementation DEAnchorView {
  DEFloatVec2 _rawValue;
  CAShapeLayer *_shape;
  CALayer *_indicator;
  BOOL _hover;
  BOOL _continuousGesture;
}

+ (CGSize)defaultSize
{
  return (CGSize) {kAnchorHardcodedSize, kAnchorHardcodedSize};
}

- (instancetype)initWithFrame:(NSRect)frame
{
  self = [super initWithFrame:frame];
  if (!self) {
    return nil;
  }

  self.wantsLayer = YES;

  NSClickGestureRecognizer *click = [[NSClickGestureRecognizer alloc] initWithTarget:self
                                                                              action:@selector(_changeAnchor:)];
  [self addGestureRecognizer:click];

  NSPanGestureRecognizer *drag = [[NSPanGestureRecognizer alloc] initWithTarget:self action:@selector(_changeAnchor:)];
  [self addGestureRecognizer:drag];

  _shape = [CAShapeLayer layer];
  [_shape de_disableActions];
  [self.layer addSublayer:_shape];

  _indicator = [CALayer layer];
  [_indicator de_disableActions];
  [self.layer addSublayer:_indicator];

  return self;
}

- (BOOL)wantsLightweightMouseEnteredExitedEvents
{
  return YES;
}

- (void)mouseEntered:(NSEvent *)theEvent
{
  if (!_hover) {
    [[DRCursor crosshairCursor] push];
  }

  _hover = YES;
}

- (void)mouseExited:(NSEvent *)theEvent
{
  if (_hover) {
    [DRCursor pop];
  }

  _hover = NO;
}

- (NSView *)hitTest:(NSPoint)aPoint
{
  return self.enabled ? [super hitTest:aPoint] : nil;
}

- (BOOL)isFlipped
{
  return YES;
}

- (void)setValue:(DEValue *)value
{
  DSetterReturnIfEqualPointers_DOES_NOT_CHECK_OBJECT_EQUALITY_AND_SHOULD_RARELY_BE_USED(_value, value);

  _value = value;
  _rawValue = [value floatVec2Value];

  [self setNeedsLayout:YES];
}

- (void)setIndicatorColor:(NSColor *)color
{
  _indicator.backgroundColor = color.CGColor;
}

- (void)setMarkColor:(NSColor *)color
{
  _shape.fillColor = color.CGColor;
}

#pragma mark - Path Drawing

+ (CGPathRef)newPathWithFrame:(CGRect)rect lineWidth:(CGFloat)thickness
{
  const CGFloat tickLength = ceil(rect.size.width / 5);

  const CGAffineTransform *m = NULL;
  CGMutablePathRef path = CGPathCreateMutable();

  // Going around clockwise
  /*
   *    0 ->
   *    +-+-+    +---+    +-+-+ 1
   *    | | |    |   |    | | | |
   *    +---+    +---+    +---+ V
   *    | |                 | |
   *    +-+                 +-+
   *
   *
   *
   *
   *    +-+      +---+      +-+
   *    | |      |   |      | |
   *    | |      |   |      | |
   *    | |      |   |      | |
   *    +-+      +---+      +-+
   *
   *
   *
   *
   *    +-+                 +-+
   *    | |                 | |
   *  ^ +---+    +---+    +---+
   *  | | | |    |   |    | | |
   *  3 +-+-+    +---+    +-+-+
   *                       <- 2
   */

  int xs[] = {
    0,
    1,
    1,
    0,
  };
  int ys[] = {
    0,
    0,
    1,
    1,
  };
  for (int side = 0; side < 4; side++) {
    int x = xs[side];
    int y = ys[side];

    // Vector along side
    int xu = xs[(side + 1) % 4] - x;
    int yu = ys[(side + 1) % 4] - y;

    // Vector towards center
    int xv = -yu;
    int yv = xu;

    // 1st tick
    {
      CGRect r = CGRectMake(
        x * rect.size.width, y * rect.size.width, tickLength * xu + thickness * xv, tickLength * yu + thickness * yv);
      CGPathAddRect(path, m, CGRectStandardize(r));
    }
    // 2nd tick
    {
      CGRect r = CGRectMake(x * rect.size.width + (rect.size.width / 2 - tickLength / 2) * xu,
                            y * rect.size.width + (rect.size.height / 2 - tickLength / 2) * yu,
                            tickLength * xu + thickness * xv,
                            tickLength * yu + thickness * yv);
      CGPathAddRect(path, m, CGRectStandardize(r));
    }
    // 3rd tick
    {
      CGRect r = CGRectMake(x * rect.size.width + (rect.size.width - tickLength) * xu,
                            y * rect.size.width + (rect.size.height - tickLength) * yu,
                            tickLength * xu + thickness * xv,
                            tickLength * yu + thickness * yv);
      CGPathAddRect(path, m, CGRectStandardize(r));
    }
  }

  const CGFloat middleSize = ceil(rect.size.width / 8);
  CGPathAddRect(
    path,
    m,
    CGRectMake(rect.size.width / 2 - middleSize / 2, rect.size.height / 2 - middleSize / 2, middleSize, middleSize));

  return path;
}

#pragma mark - Value Handling

static DEFloatVec2 roundValue(DEFloatVec2 value)
{
  if (value.x >= 1) {
    value.x = 1;
  } else if (value.x < 0) {
    value.x = 0;
  } else {
    value.x = floor(value.x * 3) / 2;
  }

  if (value.y >= 1) {
    value.y = 1;
  } else if (value.y < 0) {
    value.y = 0;
  } else {
    value.y = floor(value.y * 3) / 2;
  }

  return value;
}

- (DEFloatVec2)convertToValue:(CGPoint)point
{
  return (DEFloatVec2) {point.x / kAnchorHardcodedSize, point.y / kAnchorHardcodedSize};
}

- (void)_sendValueUpdated
{
  [self sendAction:self.action to:self.target];
}

- (void)_beginEditing
{
  [self.delegate anchorViewDidBeginEditing:self];
}

- (void)_endEditing
{
  [self.delegate anchorViewDidEndEditing:self];
}

- (void)_changeAnchor:(NSGestureRecognizer *)r
{
  CGPoint location = [r locationInView:self];

  // Handle discrete case (i.e. Click to select anchor)
  // We don't want to go through this code path for a continuous gesture
  if (r.state == NSGestureRecognizerStateRecognized && !_continuousGesture) {
    [self _beginEditing];
    [self _changeAnchorWithLocation:location];
    [self _endEditing];
    return;
  }

  // Handle continuous case (i.e. Drag around to select anchor)
  if (r.state == NSGestureRecognizerStateBegan) {
    _continuousGesture = YES;
    [self _beginEditing];
  } else if (r.state == NSGestureRecognizerStateChanged) {
    [self _changeAnchorWithLocation:location];
  } else if (r.state == NSGestureRecognizerStateCancelled || r.state == NSGestureRecognizerStateEnded ||
             r.state == NSGestureRecognizerStateFailed) {
    _continuousGesture = NO;
    [self _endEditing];
  }
}

- (void)_changeAnchorWithLocation:(CGPoint)location
{
  _rawValue = roundValue([self convertToValue:location]);
  self.value = [DEValue valueWithFloatVec2:_rawValue];
  [self _sendValueUpdated];
}

#pragma mark - Layout

- (void)layout
{
  [super layout];

  CGPathRef path = [self.class newPathWithFrame:(CGRect) {
    CGPointZero, (CGSize)
    {
      kAnchorHardcodedSize, kAnchorHardcodedSize
    }
  }
                                      lineWidth:1];
  _shape.path = path;
  _shape.frame = self.bounds;
  CGPathRelease(path);

  CGFloat indicatorSize = ceil(kAnchorHardcodedSize / 5);
  CGFloat movementLength = kAnchorHardcodedSize - indicatorSize;

  // Clamp indicator position to valid grid range (0-1)
  CGFloat clampedX = fmax(0, fmin(1, _rawValue.x));
  CGFloat clampedY = fmax(0, fmin(1, _rawValue.y));

  _indicator.frame = CGRectMake(clampedX * movementLength, clampedY * movementLength, indicatorSize, indicatorSize);
}

@end
