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

#import "DREditingLayerInfo.h"

using namespace diamond::engine;

@implementation DREditingLayerInfo

+ (instancetype)infoWithBoundingRectInRoot:(CGRect)boundingRectInRoot
           untransformedBoundingRectInRoot:(CGRect)untransformedBoundingRectInRoot
                  parentBoundingRectInRoot:(CGRect)parentBoundingRectInRoot
                    textBoundingRectInRoot:(CGRect)textBoundingRectInRoot
                        transformsFromRoot:(CATransform3D)transformsFromRoot
                                  position:(FloatVec3)position
                               anchorPoint:(FloatVec2)anchorPoint
                                pivotPoint:(FloatVec3)pivotPoint
                                  rotation:(FloatVec3)rotation
                                     scale:(FloatVec3)scale
{
  DREditingLayerInfo *info = [[self alloc] init];
  if (!info) {
    return nil;
  }

  info->_boundingRectInRoot = boundingRectInRoot;
  info->_untransformedBoundingRectInRoot = untransformedBoundingRectInRoot;
  info->_parentBoundingRectInRoot = parentBoundingRectInRoot;
  info->_textBoundingRectInRoot = textBoundingRectInRoot;
  info->_position = position;
  info->_pivotPoint = pivotPoint;
  info->_anchorPoint = anchorPoint;
  info->_rotation = rotation;
  info->_transformsFromRoot = transformsFromRoot;
  info->_scale = scale;

  return info;
}

- (BOOL)isEqual:(id)object
{
  return [object isKindOfClass:self.class] && [self isEqualToInfo:object];
}

- (BOOL)isEqualToInfo:(DREditingLayerInfo *)object
{
  return CGRectEqualToRect(_boundingRectInRoot, object.boundingRectInRoot) &&
    CGRectEqualToRect(_untransformedBoundingRectInRoot, object.untransformedBoundingRectInRoot) &&
    CGRectEqualToRect(_parentBoundingRectInRoot, object.parentBoundingRectInRoot) &&
    CGRectEqualToRect(_textBoundingRectInRoot, object.textBoundingRectInRoot) &&
    CATransform3DEqualToTransform(_transformsFromRoot, object.transformsFromRoot) && _position == object.position &&
    _pivotPoint == object.pivotPoint && _anchorPoint == object.anchorPoint && _rotation == object.rotation &&
    _scale == object.scale;
}

- (id)copyWithZone:(NSZone *)zone
{
  return self;
}

@end
