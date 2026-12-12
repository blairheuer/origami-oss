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

#import "DRShapePaths.h"

#pragma mark - DRShapePathKey

typedef NS_ENUM(NSUInteger, DRShapePathType) {
  DRShapePathTypeRenderPath,
  DRShapePathTypeEllipse,
  DRShapePathTypeRectangle,
};

@implementation DRShapePathKey {
  DRShapePathType _type;
  long _renderPathIdentifier;
  CGRect _rect;
  diamond::engine::FloatVec4 _radius;
  CGFloat _adjustment;
  BOOL _smoothCorners;
}

// Create methods for various types of paths.

+ (instancetype)newWithRenderPathIdentifier:(DRIdentifier)renderPathIdentifier
{
  auto instance = [DRShapePathKey new];
  if (!instance) {
    return nil;
  }

  instance->_type = DRShapePathTypeRenderPath;
  instance->_renderPathIdentifier = renderPathIdentifier;

  return instance;
}

+ (instancetype)newWithEllipseForRect:(const CGRect &)rect adjustment:(CGFloat)adjustment
{
  auto instance = [DRShapePathKey new];
  if (!instance) {
    return nil;
  }

  instance->_type = DRShapePathTypeEllipse;
  instance->_rect = rect;
  instance->_adjustment = adjustment;

  return instance;
}

+ (instancetype)newWithRectangleForRect:(const CGRect &)rect
                                 radius:(const diamond::engine::FloatVec4 &)radius
                          smoothCorners:(BOOL)smoothCorners
                             adjustment:(CGFloat)adjustment
{
  auto instance = [DRShapePathKey new];
  if (!instance) {
    return nil;
  }

  instance->_type = DRShapePathTypeRectangle;
  instance->_rect = rect;
  instance->_radius = radius;
  instance->_adjustment = adjustment;
  instance->_smoothCorners = smoothCorners;

  return instance;
}

// Equality checkers for varius types of paths.

- (BOOL)isEqualToRenderPathIdentifier:(DRIdentifier)renderPathIdentifier
{
  return _type == DRShapePathTypeRenderPath && _renderPathIdentifier == renderPathIdentifier;
}

- (BOOL)isEqualToEllipseForRect:(const CGRect &)rect adjustment:(CGFloat)adjustment
{
  return _type == DRShapePathTypeEllipse && CGRectEqualToRect(_rect, rect) && _adjustment == adjustment;
}

- (BOOL)isEqualToRectangleForRect:(const CGRect &)rect
                           radius:(const diamond::engine::FloatVec4 &)radius
                    smoothCorners:(BOOL)smoothCorners
                       adjustment:(CGFloat)adjustment
{
  return _type == DRShapePathTypeRectangle && CGRectEqualToRect(_rect, rect) && _radius == radius &&
    _smoothCorners == smoothCorners && _adjustment == adjustment;
}

@end
