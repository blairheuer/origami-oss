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

#import "DEDashedBorderButton.h"

#import <QuartzCore/QuartzCore.h>

#import <OrigamiStyles/NSColor+DEColors.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DEDashedBorderButton {
  CAShapeLayer *_borderLayer;
}

- (instancetype)init
{
  self = [super init];
  if (!self) {
    return nil;
  }

  _dashBorderColor = [NSColor deColorPickerBorder];
  _dashCornerRadius = 4.0;
  _dashPattern = @[ @3, @3 ];
  _dashLineWidth = 1.0;

  self.bordered = NO;
  self.wantsLayer = YES;
  self.layer.cornerRadius = _dashCornerRadius;

  _borderLayer = [CAShapeLayer layer];
  _borderLayer.fillColor = [NSColor clearColor].CGColor;
  _borderLayer.strokeColor = _dashBorderColor.CGColor;
  _borderLayer.lineWidth = _dashLineWidth;
  _borderLayer.lineDashPattern = _dashPattern;
  [self.layer addSublayer:_borderLayer];

  return self;
}

- (void)layout
{
  [super layout];
  [self _updateBorderPath];
}

#pragma mark - Property Setters

- (void)setDashBorderColor:(NSColor *)dashBorderColor
{
  _dashBorderColor = dashBorderColor;
  _borderLayer.strokeColor = dashBorderColor.CGColor;
}

- (void)setDashCornerRadius:(CGFloat)dashCornerRadius
{
  _dashCornerRadius = dashCornerRadius;
  self.layer.cornerRadius = dashCornerRadius;
  [self _updateBorderPath];
}

- (void)setDashPattern:(NSArray<NSNumber *> *)dashPattern
{
  _dashPattern = [dashPattern copy];
  _borderLayer.lineDashPattern = dashPattern;
}

- (void)setDashLineWidth:(CGFloat)dashLineWidth
{
  _dashLineWidth = dashLineWidth;
  _borderLayer.lineWidth = dashLineWidth;
  [self _updateBorderPath];
}

#pragma mark - Private

- (void)_updateBorderPath
{
  CGRect borderRect = CGRectInset(self.bounds, _dashLineWidth / 2.0, _dashLineWidth / 2.0);
  CGPathRef path = CGPathCreateWithRoundedRect(borderRect, _dashCornerRadius, _dashCornerRadius, NULL);
  _borderLayer.path = path;
  CGPathRelease(path);
}

@end

NS_ASSUME_NONNULL_END
