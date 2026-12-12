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

#import "DESwatchColorWell.h"

#include <algorithm>

#import <QuartzCore/QuartzCore.h>

#import <Common/DEGradientColor+JSON.h>
#import <Common/DRColor+MainColorSpace.h>
#import <Inspector/DEInspectorColor.h>
#import <Model/DEValue.h>
#import <OrigamiStyles/NSColor+DEColors.h>
#import <RendererBase/DRGradientLayer.h>
#import <Utils/DESafeAccess.h>
#import <Utils/DSetterDefines.h>

#import "DECheckerboardView.h"
#import "DEHairlineBorderView.h"
#import "DEInspectorColorPalette.h"

using namespace diamond::inspector;

NS_ASSUME_NONNULL_BEGIN

@implementation DESwatchColorWell {
  DEHairlineBorderView *_background;
  DECheckerboardView *_checkerboard;
  DEHairlineBorderView *_foreground;
  DRGradientLayer *_gradientLayer;
  __weak id _clickTarget;
  SEL _clickAction;
}

- (instancetype)initWithFrame:(CGRect)frame
{
  self = [super initWithFrame:frame];
  if (!self) {
    return nil;
  }

  _background = [[DEHairlineBorderView alloc] initWithFrame:CGRectZero];
  _background.cornerRadius = 4;
  _background.backgroundColor = [NSColor clearColor];
  _background.borderColor = [NSColor clearColor];
  [self addSubview:_background];

  _checkerboard = [[DECheckerboardView alloc] initWithFrame:CGRectZero];
  _checkerboard.cornerRadius = 3;
  _checkerboard.primaryColor = palette::checkerboard();
  [self addSubview:_checkerboard];

  _foreground = [[DEHairlineBorderView alloc] initWithFrame:CGRectZero];
  _foreground.cornerRadius = 3;
  _foreground.borderColor = [NSColor clearColor];
  [self addSubview:_foreground];

  return self;
}

#pragma mark - Properties

- (void)setTarget:(nullable id)target forClickAction:(SEL)action
{
  _clickTarget = target;
  _clickAction = action;
}

- (void)setValue:(nullable DEValue *)value
{
  [super setValue:value];
  if (value != nil) {
    self.color = value.colorValue;
  }

  [self setNeedsDisplay:YES];
}

- (void)setSelected:(BOOL)selected
{
  DSetterReturnIfSameValue(_selected, selected);
  _selected = selected;
  [self setNeedsDisplay:YES];
}

#pragma mark - Layout & Display

- (void)layout
{
  [super layout];
  const CGRect bounds = self.bounds;
  _background.frame = bounds;

  // Inset the color area to leave room for the outer border
  const CGFloat borderWidth = self.layer.borderWidth;
  const CGFloat outerCornerRadius = self.layer.cornerRadius;
  CGRect foregroundFrame = CGRectInset(bounds, borderWidth, borderWidth);
  _checkerboard.frame = foregroundFrame;
  _foreground.frame = foregroundFrame;

  // Adjust inner corner radius to match the inner curve of the outer border
  CGFloat innerCornerRadius = std::max(0.0, outerCornerRadius - borderWidth);
  _checkerboard.cornerRadius = innerCornerRadius;
  _foreground.cornerRadius = innerCornerRadius;
  _gradientLayer.cornerRadius = innerCornerRadius;

  _gradientLayer.frame = _foreground.bounds;
}

- (BOOL)wantsUpdateLayer
{
  return YES;
}

- (void)updateLayer
{
  [super updateLayer];

  DEValue *value = self.value;
  if (value) {
    auto gradientColor = value.gradientColorValue;

    // If gradientColorValue returned NONE, check if it's an unstructured format
    if (gradientColor.type == diamond::engine::GradientColorType::NONE) {
      NSDictionary *gradientDict = DESafeDictionary(value.unstructured);
      if (gradientDict) {
        DEGradientColor *model = [DEGradientColor fromDictionaryRepresentation:gradientDict];
        if (model && model.stops.count >= 2) {
          gradientColor = [model toEngineGradientColor];
        }
      }
    }

    if (gradientColor.type != diamond::engine::GradientColorType::NONE && gradientColor.gradientStops.size() >= 2) {
      [self _updateGradientLayer:gradientColor];
      return;
    }
  }

  [self _removeGradientLayer];
  _foreground.backgroundColor = [DRColor colorWithMainColorSpace:self.color];
}

- (void)_updateGradientLayer:(const diamond::engine::GradientColor &)gradientColor
{
  if (!_gradientLayer) {
    _gradientLayer = [DRGradientLayer layer];
    _gradientLayer.cornerRadius = _foreground.cornerRadius;
    _gradientLayer.masksToBounds = YES;
    [_foreground.layer addSublayer:_gradientLayer];
  }
  _gradientLayer.frame = _foreground.bounds;
  [_gradientLayer configureWithGradientColor:gradientColor];
  _foreground.backgroundColor = nil;
}

- (void)_removeGradientLayer
{
  [_gradientLayer removeFromSuperlayer];
  _gradientLayer = nil;
}

#pragma mark - Focus Ring

- (NSRect)focusRingMaskBounds
{
  return self.bounds;
}

- (void)drawFocusRingMask
{
  [[NSBezierPath bezierPathWithRoundedRect:self.focusRingMaskBounds xRadius:4 yRadius:4] fill];
}

#pragma mark - Event Handling

- (void)mouseDown:(NSEvent *)event
{
  if (self.enabled && _clickTarget && _clickAction) {
    [NSApp sendAction:_clickAction to:_clickTarget from:self];
  }
}

@end

NS_ASSUME_NONNULL_END
