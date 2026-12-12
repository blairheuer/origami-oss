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

#import "DEColorSliderController.h"

#import <DEReportObjC/DEReportObjC.h>
#import <ViewUtils/DEColorSliderView.h>
#import <ViewUtils/DECustomBackgroundLayer.h>

NS_ASSUME_NONNULL_BEGIN

@interface DEColorSliderController () <DEColorSliderDelegate>
@end

@implementation DEColorSliderController {
  DEColorSliderView *_slider;
  DECustomBackgroundLayer *_background;
  __weak id<DERGBAChange> _delegate;
  diamond::engine::hsva _color;
  DEColorSliderType _type;
  BOOL _ignoreAlphaChannel;
}

static DECustomBackgroundLayer *_backgroundFromType(const DEColorSliderType type)
{
  switch (type) {
    case DEColorSliderTypeAlpha:
      return [DECustomBackgroundLayer colorAlphaGradient];
    case DEColorSliderTypeHue:
      return [DECustomBackgroundLayer hueGradient];
    default:
      DE_SWITCH_UNEXPECTED_VALUE_REPORT_AND_ABORT(DEColorSliderType, type);
  }
}

- (instancetype)initWithDelegate:(id<DERGBAChange>)delegate type:(const DEColorSliderType)type
{
  self = [super init];
  if (!self) {
    return nil;
  }

  _delegate = delegate;
  _background = _backgroundFromType(type);
  _ignoreAlphaChannel = (type == DEColorSliderTypeHue);
  _type = type;

  _slider = [DEColorSliderView new];
  _slider.delegate = self;
  _slider.backgroundLayer = _background.layer;

  return self;
}

- (void)setColor:(diamond::engine::hsva)color
{
  if (_color == color) {
    return;
  }

  // If hue hasn't changed don't try to update the UI just the model.
  if (diamond::math::FloatsEqual(color.h, _color.h) && _type == DEColorSliderTypeHue) {
    _color = color;
    return;
  }

  _color = color;

  diamond::engine::Float value = 0.f;
  switch (_type) {
    case DEColorSliderTypeAlpha:
      value = color.a;
      _background.color = colorFromHSVA(color, YES);
      break;
    case DEColorSliderTypeHue:
      value = color.h;
      [_slider setKnobColor:[NSColor colorWithHue:value saturation:1.0f brightness:1.0f alpha:1.0]];
      break;
    default:
      DE_SWITCH_UNEXPECTED_VALUE_REPORT(DEColorSliderType, _type);
      break;
  }

  [_slider setValue:value];
}

- (DYView *)view
{
  return _slider;
}

- (void)valueChanged:(DEColorSliderView *)control value:(CGFloat)value
{
  switch (_type) {
    case DEColorSliderTypeAlpha:
      _color.a = value;
      _background.color = colorFromHSVA(_color, YES);
      break;
    case DEColorSliderTypeHue:
      _color.h = value;
      [_slider setKnobColor:[NSColor colorWithHue:_color.h saturation:1.0f brightness:1.0f alpha:1.0]];
      break;
    default:
      DE_SWITCH_UNEXPECTED_VALUE_REPORT(DEColorSliderType, _type);
      break;
  }

  [_delegate colorChanged:_color];
}

@end

NS_ASSUME_NONNULL_END
