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

#import "DEXYSliderView.h"

#import <OrigamiStyles/NSColor+DEColors.h>
#import <Utils/CGGeometry+DAdditions.h>
#import <ViewUtils/DEKnobView.h>
#import <diamond/foundation/dmath.h>

#pragma mark - Constants

static const CGFloat kDEColorPickerCornerRadius = 6.0;
static const CGFloat kDEColorPickerBorder = 1.;

NS_ASSUME_NONNULL_BEGIN

@implementation DEXYSliderView {
  DEKnobView *_knob;
  diamond::engine::FloatVec2 _value;
}

- (instancetype)initWithFrame:(CGRect)frame
{
  self = [super initWithFrame:frame];
  if (!self) {
    return nil;
  }

  self.layer.cornerRadius = kDEColorPickerCornerRadius;
  self.layer.borderColor = [NSColor deColorPickerBorder].CGColor;
  self.layer.borderWidth = kDEColorPickerBorder;

  _knob = [DEKnobView knobView];
  // knob view calls itself setFrame which is why this doesn't need to be part of DYLayout.
  [self addSubview:(id<DYViewProtocol>)_knob];

  _value = {};

  return self;
}

- (void)setValue:(diamond::engine::FloatVec2)value
{
  // Clamp value to make sure is between [0-1] in both axis.
  const auto safeValue = diamond::engine::max({0., 0.}, diamond::engine::min(value, {1., 1.}));
  _value = safeValue;

  // If bounds are not valid we just update the internal value
  // but don't try to update the UI as it's likely not ready.
  if (CGRectIsEmpty(self.bounds) || CGRectIsInfinite(self.bounds)) {
    return;
  }

  const CGPoint point = {.x = self.bounds.size.width * safeValue.x, .y = self.bounds.size.height * safeValue.y};

  [self _updateUIWithPosition:point];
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

  const CGPoint point = {.x = self.bounds.size.width * _value.x, .y = self.bounds.size.height * _value.y};

  [self _updateUIWithPosition:point];
}

#pragma mark - Utilities

- (void)_updateValueAndDelegate:(const diamond::engine::FloatVec2)newValue
{
  if (_value != newValue) {
    _value = newValue;
    [_delegate valueChanged:self value:_value];
  }
}

- (CGPoint)_updateUIWithPosition:(NSPoint)point
{
  const CGPoint safePoint = CGPointClipToSize(point, self.bounds.size);
  [_knob setCenterPosition:safePoint];
  return safePoint;
}

- (void)_updateValuesWithPosition:(NSPoint)point
{
  const CGPoint safePoint = [self _updateUIWithPosition:point];
  const CGPoint normalized = CGPointNormalizedWithSize(safePoint, self.bounds.size);

  [self _updateValueAndDelegate:{normalized.x, normalized.y}];
}

#pragma mark - Mouse Events

- (void)mouseDown:(NSEvent *)theEvent
{
  NSPoint mouseLocation = [theEvent locationInWindow];
  mouseLocation = [self convertPoint:mouseLocation fromView:nil];
  [self _updateValuesWithPosition:mouseLocation];
}

- (void)mouseDragged:(NSEvent *)theEvent
{
  NSPoint mouseLocation = [theEvent locationInWindow];
  mouseLocation = [self convertPoint:mouseLocation fromView:nil];
  [self _updateValuesWithPosition:mouseLocation];
}

@end

NS_ASSUME_NONNULL_END
