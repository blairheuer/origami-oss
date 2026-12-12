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

#import "DECanvasEditingLayerInfo.h"

#import <EditorLib/DELayout.h>
#import <Renderer/DREditingLayerInfo.h>
#import <Utils/CGGeometry+DAdditions.h>
#import <diamond/utils/math.h>

// Conversion helpers
NS_INLINE DEFloatVec2 toVec2(diamond::engine::FloatVec2 v2)
{
  return {v2.x, v2.y};
};

NS_INLINE DEFloatVec3 toVec3(diamond::engine::FloatVec3 v3)
{
  return {v3.x, v3.y, v3.z};
};

@implementation DECanvasEditingLayerInfo {
  DREditingLayerInfo *_rendererInfo;
  DEFloatVec3 _position;
  DEFloatVec3 _rotation;
  DEFloatVec3 _pivot;
  DEFloatVec2 _size;
  DEFloatVec2 _anchor;
}

+ (instancetype)infoWithRendererBoundingRectInfo:(DREditingLayerInfo *)rendererInfo
                            transformFromContent:(CGAffineTransform)transformFromContent
{
  DECanvasEditingLayerInfo *info = [[self alloc] init];
  if (!info) {
    return nil;
  }

  info->_rendererInfo = [rendererInfo copy];
  info->_boundingRect = rendererInfo.boundingRectInRoot;
  info->_transformedBoundingRect = CGRectApplyAffineTransform(rendererInfo.boundingRectInRoot, transformFromContent);
  if (CGRectHasNaNs(info->_transformedBoundingRect)) {
    // After applying the transform we can get into an infinite rect (specially for big values of z-Index) in this case we just fallback to ZeroRect
    info->_transformedBoundingRect = CGRectZero;
  }

  info->_normalizedBoundingRect = rendererInfo.untransformedBoundingRectInRoot;
  info->_transformedNormalizedBoundingRect =
    CGRectApplyAffineTransform(rendererInfo.untransformedBoundingRectInRoot, transformFromContent);
  if (CGRectHasNaNs(info->_transformedNormalizedBoundingRect)) {
    info->_transformedNormalizedBoundingRect = CGRectZero;
  }
  info->_textBoundingRect = rendererInfo.textBoundingRectInRoot;

  info->_position = toVec3(rendererInfo.position);
  info->_rotation = toVec3(rendererInfo.rotation);
  info->_pivot = toVec3(rendererInfo.pivotPoint);
  info->_anchor = toVec2(rendererInfo.anchorPoint);
  info->_size = toVec2({rendererInfo.untransformedBoundingRectInRoot.size.width,
                        rendererInfo.untransformedBoundingRectInRoot.size.height});
  info->_layerTransform = rendererInfo.transformsFromRoot;
  info->_scale = rendererInfo.scale;
  info->_parentBoundingRect = rendererInfo.parentBoundingRectInRoot;

  return info;
}

- (CGFloat)zRotationInRadians
{
  return atan2(_layerTransform.m12, _layerTransform.m11);
}

- (CGPoint)boundingRectPositionForHandle:(DELayerHandle)handle rect:(CGRect)rect
{
  // Find the point on the rect and rotate around the pivot point
  CGPoint onRect = [self findPointOnRect:rect anchor:layerHandleAnchorPoint(handle)];
  // Pivot is always the center in this case
  CGPoint pivotPoint = [self findPointOnRect:rect anchor:{0.5, 0.5}];
  // Rotate around the pivot point
  return CGPointRotate(onRect, pivotPoint, self.zRotationInRadians);
}

- (CGPoint)findPointOnRect:(CGRect)rect anchor:(CGPoint)anchor
{
  return (CGPoint) {rect.origin.x + (rect.size.width * anchor.x), rect.origin.y + (rect.size.height * anchor.y)};
}

- (id)copyWithZone:(NSZone *)zone
{
  return self;
}

- (instancetype)infoWithTransform:(CGAffineTransform)transform
{
  return [self.class infoWithRendererBoundingRectInfo:_rendererInfo transformFromContent:transform];
}

- (BOOL)isEqual:(DECanvasEditingLayerInfo *)object
{
  if (self == object) {
    return YES;
  }

  if (![self isKindOfClass:[object class]]) {
    return NO;
  }

  return CGRectEqualToRect(_normalizedBoundingRect, object->_normalizedBoundingRect) &&
    CGRectEqualToRect(_transformedNormalizedBoundingRect, object->_transformedNormalizedBoundingRect) &&
    CGRectEqualToRect(_boundingRect, object->_boundingRect) &&
    CGRectEqualToRect(_transformedBoundingRect, object->_transformedBoundingRect) &&
    CGRectEqualToRect(_textBoundingRect, object->_textBoundingRect) && _position == object->_position &&
    _size == object->_size && _rotation == object->_rotation && _anchor == object->_anchor &&
    _pivot == object->_pivot && _scale == object->_scale &&
    CGRectEqualToRect(_parentBoundingRect, object->_parentBoundingRect) &&
    CATransform3DEqualToTransform(_layerTransform, object->_layerTransform);
}

@end
