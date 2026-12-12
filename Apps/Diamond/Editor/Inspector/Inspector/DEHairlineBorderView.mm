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

#import "DEHairlineBorderView.h"

#import <Utils/DSetterDefines.h>
#import <ViewUtils/NSView+BackingScaleFactor.h>

@implementation DEHairlineBorderView

#pragma mark - Properties

- (void)setBorderColor:(NSColor *)borderColor
{
  DSetterReturnIfEqualObjects(_borderColor, borderColor);
  _borderColor = [borderColor copy];
  [self setNeedsDisplay:YES];
}

- (void)setCornerRadius:(CGFloat)cornerRadius
{
  if (_cornerRadius != cornerRadius) {
    _cornerRadius = cornerRadius;
    [self setNeedsDisplay:YES];
  }
}

#pragma mark - Layout & Display

- (BOOL)wantsUpdateLayer
{
  return YES;
}

- (void)updateLayer
{
  [super updateLayer];

  CALayer *layer = self.layer;
  layer.borderColor = _borderColor.CGColor;
  const CGFloat scale = self.de_backingScaleFactor;
  if (_borderColor) {
    layer.borderWidth = (scale > 0) ? (1 / scale) : 1;
  } else {
    layer.borderWidth = 0;
  }
  layer.cornerRadius = _cornerRadius;
}

@end
