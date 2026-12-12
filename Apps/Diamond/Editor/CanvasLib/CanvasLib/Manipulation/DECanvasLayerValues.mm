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

#import "DECanvasLayerValues.h"

#import <EditorLib/DELayout.h>
#import <Model/DEValue.h>
#import <Utils/CGGeometry+DAdditions.h>
#import <Utils/NSArray+DAdditions.h>
#import <ViewUtils/DEGraphicsUtils.h>
#import <diamond/foundation/types.h>

#import "DECanvasGuidesModel.h"
#import "DECanvasLayerState.h"
#import "DESnappingGuide.h"

@implementation DECanvasLayerValues

+ (instancetype)layerValuesForState:(DECanvasLayerUpdatedState *)state
                         snapResult:(DECanvasSnapResult *)lastSnapResult
                        screenScale:(CGFloat)screenScale
               shouldRoundPositionX:(BOOL)shouldRoundPositionX
               shouldRoundPositionY:(BOOL)shouldRoundPositionY
               shouldRoundSizeWidth:(BOOL)shouldRoundSizeWidth
              shouldRoundSizeHeight:(BOOL)shouldRoundSizeHeight
          rotationRoundingPrecision:(CGFloat)rotationRoundingPrecision
{
  DECanvasLayerValues *values = [[self alloc] init];
  if (!values) {
    return nil;
  }

  [values _calculateValuesWithState:state
                         snapResult:lastSnapResult
                        screenScale:screenScale
               shouldRoundPositionX:shouldRoundPositionX
               shouldRoundPositionY:shouldRoundPositionY
               shouldRoundSizeWidth:shouldRoundSizeWidth
              shouldRoundSizeHeight:shouldRoundSizeHeight
          rotationRoundingPrecision:rotationRoundingPrecision];

  return values;
}

- (void)_calculateValuesWithState:(DECanvasLayerUpdatedState *)state
                       snapResult:(DECanvasSnapResult *)lastSnapResult
                      screenScale:(CGFloat)screenScale
             shouldRoundPositionX:(BOOL)shouldRoundPositionX
             shouldRoundPositionY:(BOOL)shouldRoundPositionY
             shouldRoundSizeWidth:(BOOL)shouldRoundSizeWidth
            shouldRoundSizeHeight:(BOOL)shouldRoundSizeHeight
        rotationRoundingPrecision:(CGFloat)rotationRoundingPrecision
{
  CGRect newBoundingRect = state.boundingRect;

  CGFloat initialRotation = state.initialState.rotation.z;

  // This gets rounded first, so then we work out the position relative to the rounded values.
  BOOL initiallyRotated = ABS(initialRotation) < FLT_EPSILON;
  if (initiallyRotated &&
      (shouldRoundPositionX || shouldRoundPositionY || shouldRoundSizeWidth || shouldRoundSizeHeight)) {
    // Floor position and ceil size to match behavior in roundRectToPoints.
    newBoundingRect =
      NSMakeRect(shouldRoundPositionX ? floor(newBoundingRect.origin.x) : newBoundingRect.origin.x,
                 shouldRoundPositionY ? floor(newBoundingRect.origin.y) : newBoundingRect.origin.y,
                 shouldRoundSizeWidth ? ceil(newBoundingRect.size.width) : newBoundingRect.size.width,
                 shouldRoundSizeHeight ? ceil(newBoundingRect.size.height) : newBoundingRect.size.height);
  }

  const CGRect initialBoundingRect = state.initialState.boundingRect;
  const DEFloatVec2 initialAnchor = state.initialState.anchor;
  CGPoint positionOffset = rectPoint(newBoundingRect, initialAnchor) - rectPoint(initialBoundingRect, initialAnchor);
  _position = (DEFloatVec3) {
    state.initialState.position.x + positionOffset.x,
    state.initialState.position.y + positionOffset.y,
    state.initialState.position.z,
  };
  _positionChanged = !CGPointEqualToPoint(positionOffset, CGPointZero);

  const CGSize sizeOffset = CGSizeSubtract(newBoundingRect.size, state.initialState.boundingRect.size);
  diamond::engine::DimensionVec2 initialDimensionVec2 = state.initialState.size.dimensionVec2Value;
  diamond::engine::Dimension width = initialDimensionVec2.x;
  diamond::engine::Dimension height = initialDimensionVec2.y;

  if (lastSnapResult.manipulationConstraints.canModifyWidth) {
    if (lastSnapResult.snappedWidthToGuide &&
        [lastSnapResult.snappedWidthToGuide isKindOfClass:[DEDimensionSnappingGuide class]] &&
        lastSnapResult.snappedWidthToGuide.axis == DECanvasGuideAxisHorizontal) {
      width = ((DEDimensionSnappingGuide *)lastSnapResult.snappedWidthToGuide).value;
    } else {
      width = diamond::engine::DimensionMake(ceil(initialBoundingRect.size.width + sizeOffset.width));
    }
  }

  if (lastSnapResult.manipulationConstraints.canModifyHeight) {
    if (lastSnapResult.snappedHeightToGuide &&
        [lastSnapResult.snappedHeightToGuide isKindOfClass:[DEDimensionSnappingGuide class]] &&
        lastSnapResult.snappedHeightToGuide.axis == DECanvasGuideAxisVertical) {
      height = ((DEDimensionSnappingGuide *)lastSnapResult.snappedHeightToGuide).value;
    } else {
      height = diamond::engine::DimensionMake(ceil(initialBoundingRect.size.height + sizeOffset.height));
    }
  }

  diamond::engine::DimensionVec2 dimensionVec2 = diamond::engine::DimensionVec2(width, height);
  _size = [DEValue valueWithDimensionVec2:dimensionVec2];
  _sizeChanged =
    lastSnapResult.manipulationConstraints.canModifyWidth || lastSnapResult.manipulationConstraints.canModifyHeight;

  CGFloat rotationOffset = rotationFromTransform(state.transform) - rotationFromTransform(state.initialState.transform);
  const CGFloat newRotation = initialRotation + (rotationOffset * 180.0 / M_PI);
  _rotation = (DEFloatVec3) {state.initialState.rotation.x,
                             state.initialState.rotation.y,
                             roundToFactor(newRotation, rotationRoundingPrecision)};
  _rotationChanged = fabs(rotationOffset) > FLT_EPSILON;
}

static inline CGPoint rectPoint(CGRect rect, DEFloatVec2 anchor)
{
  return (CGPoint) {rect.origin.x + (rect.size.width * anchor.x), rect.origin.y + (rect.size.height * anchor.y)};
}

static inline DEFloat rotationFromTransform(CATransform3D t)
{
  return atan2(t.m12, t.m11);
}

@end
