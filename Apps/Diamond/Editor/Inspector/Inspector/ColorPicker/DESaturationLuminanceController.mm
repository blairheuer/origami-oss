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

#import "DESaturationLuminanceController.h"

#import <ViewUtils/DECustomBackgroundLayer.h>
#import <ViewUtils/DEXYSliderView.h>

NS_ASSUME_NONNULL_BEGIN

@interface DESaturationLuminanceController () <DEXYSliderDelegate>
@end

@implementation DESaturationLuminanceController {
  DEXYSliderView *_slider;
  DECustomBackgroundLayer *_background;
  __weak id<DERGBAChange> _delegate;
  diamond::engine::hsva _color;
}

- (instancetype)initWithDelegate:(id<DERGBAChange>)delegate
{
  self = [super init];
  if (!self) {
    return nil;
  }

  _delegate = delegate;
  _background = [DECustomBackgroundLayer saturationLuminanceGradient];

  _slider = [[DEXYSliderView alloc] initWithFrame:CGRectZero];
  _slider.delegate = self;
  [_slider.layer addSublayer:_background.layer];
  return self;
}

- (void)setColor:(diamond::engine::hsva)color
{
  if (_color == color) {
    return;
  }

  _color = color;

  [_slider setKnobColor:colorFromHSVA(color, YES)];

  [_slider setValue:{color.s, 1. - color.v}];
  _background.color = [NSColor colorWithHue:color.h saturation:1.0 brightness:1.0 alpha:1.0];
}

- (DYView *)view
{
  return _slider;
}

- (void)valueChanged:(DEXYSliderView *)control value:(diamond::engine::FloatVec2)value
{
  _color.s = value.x;
  _color.v = 1. - value.y; // flip to match the coordinate system.

  [_slider setKnobColor:colorFromHSVA(_color, YES)];
  [_delegate colorChanged:_color];
}

@end

NS_ASSUME_NONNULL_END
