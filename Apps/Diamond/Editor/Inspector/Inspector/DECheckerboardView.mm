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

#import "DECheckerboardView.h"

#import <ViewUtils/DELayerUtils.h>

#import "DECheckerboardLayer.h"

@implementation DECheckerboardView {
  DECheckerboardLayer *_checkerboardLayer;
}

- (instancetype)initWithFrame:(CGRect)frame
{
  self = [super initWithFrame:frame];
  if (!self) {
    return nil;
  }

  _checkerboardLayer = [[DECheckerboardLayer alloc] init];
  [_checkerboardLayer de_disableActions];
  [self.layer addSublayer:_checkerboardLayer];

  return self;
}

#pragma mark - Properties

- (void)setComponentSize:(CGFloat)componentSize
{
  _checkerboardLayer.componentSize = componentSize;
}

- (CGFloat)componentSize
{
  return _checkerboardLayer.componentSize;
}

- (void)setPrimaryColor:(NSColor *)primaryColor
{
  _checkerboardLayer.primaryColor = primaryColor;
}

- (NSColor *)primaryColor
{
  return _checkerboardLayer.primaryColor;
}

- (void)setSecondaryColor:(NSColor *)secondaryColor
{
  _checkerboardLayer.secondaryColor = secondaryColor;
}

- (NSColor *)secondaryColor
{
  return _checkerboardLayer.secondaryColor;
}

- (void)setCornerRadius:(CGFloat)cornerRadius
{
  _checkerboardLayer.cornerRadius = cornerRadius;
}

- (CGFloat)cornerRadius
{
  return _checkerboardLayer.cornerRadius;
}

#pragma mark - Layout & Display

- (void)layout
{
  [super layout];
  _checkerboardLayer.frame = self.bounds;
}

#pragma mark - Misc

- (void)viewDidChangeBackingProperties
{
  [super viewDidChangeBackingProperties];
  _checkerboardLayer.contentsScale = self.layer.contentsScale;
}

@end
