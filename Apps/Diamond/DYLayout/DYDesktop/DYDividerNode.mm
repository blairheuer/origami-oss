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

#import "DYDividerNode.h"

#import <DEReportObjC/DEReportObjC.h>
#import <DYDesktop/DYView.h>
#import <DYLayout/DYLayout.h>

@implementation DYDividerNode {
  DYView *_dividerView;
}

+ (instancetype)horizontalDividerWithColor:(NSColor *)color
{
  return [[self alloc] initWithColor:color withThickness:1.0 direction:DYDividerDirectionHorizontal];
}

+ (instancetype)verticalDividerWithColor:(NSColor *)color
{
  return [[self alloc] initWithColor:color withThickness:1.0 direction:DYDividerDirectionVertical];
}

- (instancetype)initWithColor:(NSColor *)color withThickness:(CGFloat)thickness direction:(DYDividerDirection)direction
{
  DYView *dividerView = [DYView new];
  self = [super initWithView:dividerView];
  if (self == nil) {
    return nil;
  }

  _dividerView = dividerView;
  self.direction = direction;
  self.thickness = thickness;
  self.color = color;
  return self;
}

- (void)setThickness:(CGFloat)thickness
{
  _thickness = thickness;
  [self _updateSize];
}

- (void)setDirection:(DYDividerDirection)direction
{
  _direction = direction;

  [self _updateSize];
}

- (void)_updateSize
{
  DYDimension *const thickness = [DYDimension Fixed:_thickness];
  DYDimension *width = DYDimension.Grow;
  DYDimension *height = DYDimension.Grow;
  switch (_direction) {
    case DYDividerDirectionHorizontal:
      height = thickness;
      break;
    case DYDividerDirectionVertical:
      width = thickness;
      break;
    default:
      DE_SWITCH_UNEXPECTED_VALUE_REPORT(DYDividerDirection, _direction);
      break;
  }

  self.size = [DYSize W:width H:height];
  [self setNeedsLayout];
}

- (void)setColor:(NSColor *)color
{
  _color = color;
  _dividerView.backgroundColor = color;
}

@end
