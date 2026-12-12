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

#import "DEColorSliderView.h"

#import <DYLayout/DYLayout.h>
#import <OrigamiStyles/NSColor+DEColors.h>
#import <Utils/CGGeometry+DAdditions.h>
#import <ViewUtils/DEKnobView.h>
#import <diamond/foundation/dmath.h>
#import <diamond/utils/math.h>

#pragma mark - Constants

static const CGFloat kDEColorPickerSliderBarHeight = 8.;

NS_ASSUME_NONNULL_BEGIN

@implementation DEColorSliderView {
  DYContainer *_root;
  DYView *_containerView;
  DEKnobView *_knob;
  DYView *_barSlider;
  CALayer *_backgroundLayer;
  CGFloat _value;
}

- (instancetype)init
{
  self = [super initWithFrame:NSZeroRect];
  if (!self) {
    return nil;
  }

  _containerView = [DYView new];
  _root = [DYContainer newWithView:_containerView];
  _root.direction = DYContainerDirectionVertical;
  _root.alignment = DYAlignmentCenter;

  [self addSubview:_containerView];

  _barSlider = [[DYView alloc] initWithFrame:CGRectZero];
  DYNode *barNode = [DYNode newWithView:_barSlider];
  barNode.size = [DYSize W:DYDimension.Grow H:[DYDimension Fixed:kDEColorPickerSliderBarHeight]];

  _barSlider.layer.cornerRadius = kDEColorPickerSliderBarHeight / 2.;
  _barSlider.layer.masksToBounds = YES;
  _barSlider.backgroundColor = [NSColor deUIWhite100];

  [_root addChild:barNode];

  _knob = [DEKnobView knobView];
  // knob view calls itself setFrame which is why this doesn't need to be part of DYLayout.
  [_containerView addSubview:(id<DYViewProtocol>)_knob];

  return self;
}

- (void)setFrame:(NSRect)frame
{
  [super setFrame:frame];
  _root.size = [DYSize fromCGSize:frame.size];
  [_root setNeedsLayout];
}

#pragma mark - DYAutoSizableView

- (CGSize)autoSize:(CGSize)availableSize
{
  return {availableSize.width, _knob.bounds.size.height};
}

- (BOOL)hasFixedSize
{
  return NO;
}

- (void)setBackgroundLayer:(nullable CALayer *)backgroundLayer
{
  if (_backgroundLayer) {
    [_backgroundLayer removeFromSuperlayer];
  }

  if (backgroundLayer) {
    _backgroundLayer = backgroundLayer;
    [_barSlider.layer addSublayer:backgroundLayer];
  }
}

- (nullable CALayer *)backgroundLayer
{
  return _backgroundLayer;
}

- (void)setValue:(CGFloat)value
{
  // Clamp value to make sure is between [0-1].
  const CGFloat safeValue = std::max(0., std::min(value, 1.));
  _value = safeValue;

  // If bounds are not valid we just update the internal value
  // but don't try to update the UI as it's likely not ready.
  if (CGRectIsEmpty(self.bounds) || CGRectIsInfinite(self.bounds)) {
    return;
  }

  [self _updateUIWithXPositionAndReturnProgress:self.bounds.size.width * safeValue];
}

- (void)setKnobColor:(NSColor *)color
{
  [_knob setColor:color];
}

- (void)layout
{
  // Make sure to try to update the UI after the layout pass.
  // This also comes handy if we have a pending value when the bounds were invalid.
  [super layout];
  [self _updateUIWithXPositionAndReturnProgress:self.bounds.size.width * _value];
}

#pragma mark - Utilities

- (void)_updateValueAndDelegate:(const CGFloat)newValue
{
  if (!diamond::math::FloatsEqual(_value, newValue)) {
    _value = newValue;
    [_delegate valueChanged:self value:_value];
  }
}

- (CGFloat)_updateUIWithXPositionAndReturnProgress:(CGFloat)xPos
{
  const CGFloat knobWidth = _knob.bounds.size.width;
  const CGFloat halfWidth = knobWidth / 2.;
  const CGFloat value = std::max(halfWidth, std::min(xPos, self.bounds.size.width - halfWidth));

  const CGFloat dividend = (value - halfWidth);
  const CGFloat divisor = (self.bounds.size.width - knobWidth);
  const CGFloat progress = dividend / divisor;

  [_knob setCenterPosition:{value, halfWidth}];
  return progress;
}

- (void)_updateValuesWithXPosition:(CGFloat)xPos
{
  const CGFloat progress = [self _updateUIWithXPositionAndReturnProgress:xPos];
  [self _updateValueAndDelegate:progress];
}

#pragma mark - Mouse Events

- (void)mouseDown:(NSEvent *)theEvent
{
  NSPoint mouseLocation = [theEvent locationInWindow];
  mouseLocation = [self convertPoint:mouseLocation fromView:nil];
  [self _updateValuesWithXPosition:mouseLocation.x];
}

- (void)mouseDragged:(NSEvent *)theEvent
{
  NSPoint mouseLocation = [theEvent locationInWindow];
  mouseLocation = [self convertPoint:mouseLocation fromView:nil];
  [self _updateValuesWithXPosition:mouseLocation.x];
}

@end

NS_ASSUME_NONNULL_END
