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

#import "DEInspectorImageView.h"

#import <QuartzCore/QuartzCore.h>

#import <Utils/DSetterDefines.h>
#import <ViewUtils/DELayerUtils.h>
#import <ViewUtils/NSView+BackingScaleFactor.h>

#import "DECheckerboardLayer.h"
#import "DEInspectorColorPalette.h"

@implementation DEInspectorImageView {
  DECheckerboardLayer *_checkerboardLayer;
  CALayer *_imageLayer;
}

- (instancetype)init
{
  self = [super initWithFrame:CGRectZero];
  if (!self) {
    return nil;
  }
  _contentsGravity = kCAGravityResizeAspectFill;

  CALayer *layer = self.layer;

  _checkerboardLayer = [[DECheckerboardLayer alloc] init];
  _checkerboardLayer.primaryColor = diamond::inspector::palette::checkerboard();
  _checkerboardLayer.secondaryColor = [NSColor whiteColor];
  [_checkerboardLayer de_disableActions];
  [layer addSublayer:_checkerboardLayer];

  _imageLayer = [CALayer new];
  _imageLayer.masksToBounds = YES;
  [_imageLayer de_disableActions];
  [layer addSublayer:_imageLayer];

  return self;
}

- (void)setShowCheckerboardBackground:(BOOL)showCheckerboardBackground
{
  _showCheckerboardBackground = showCheckerboardBackground;
  if (showCheckerboardBackground) {
    _checkerboardLayer.primaryColor = diamond::inspector::palette::checkerboard();
  } else {
    _checkerboardLayer.primaryColor = [NSColor whiteColor];
  }
}

#pragma mark - Properties

- (void)setImage:(NSImage *)image
{
  DSetterReturnIfEqualPointers_DOES_NOT_CHECK_OBJECT_EQUALITY_AND_SHOULD_RARELY_BE_USED(_image, image);
  _image = image;
  [self setNeedsDisplay:YES];
}

- (void)setContentsGravity:(NSString *)contentsGravity
{
  DSetterReturnIfEqualObjects(_contentsGravity, contentsGravity);
  _contentsGravity = [contentsGravity copy];
  [self setNeedsDisplay:YES];
}

- (void)setBorderColor:(NSColor *)borderColor
{
  DSetterReturnIfEqualObjects(_borderColor, borderColor);
  _borderColor = [borderColor copy];
  [self setNeedsDisplay:YES];
}

- (void)setCornerRadius:(CGFloat)cornerRadius
{
  DSetterReturnIfSameValue(_cornerRadius, cornerRadius);
  _cornerRadius = cornerRadius;
  [self setNeedsDisplay:YES];
}

#pragma mark - Layout & Display

- (void)layout
{
  [super layout];
  const CGRect bounds = self.bounds;
  _checkerboardLayer.frame = bounds;
  _imageLayer.frame = bounds;
}

- (BOOL)wantsUpdateLayer
{
  return YES;
}

- (void)updateLayer
{
  [super updateLayer];
  _imageLayer.contents = _image;
  _imageLayer.contentsGravity = _contentsGravity;
  _imageLayer.borderColor = _borderColor.CGColor;
  const CGFloat scale = self.de_backingScaleFactor;
  _imageLayer.borderWidth = 1 / scale;
  _imageLayer.cornerRadius = _cornerRadius;
  _checkerboardLayer.cornerRadius = _cornerRadius;
}

#pragma mark - Misc

/**
 View's layers have the correct contentScale factor set.
 Sublayers of view's layers do not.

 We're setting the contents of these layers directly (or drawing into them)
 so we need to update their scale factors when it changes. If not, their
 backing CGContexts have a scale of 1 and then the contents are scaled up by
 self.layer to be 2 and things are all blurry.
 */
- (void)viewDidChangeBackingProperties
{
  [super viewDidChangeBackingProperties];
  _checkerboardLayer.contentsScale = self.layer.contentsScale;
  _imageLayer.contentsScale = self.layer.contentsScale;
}

@end
