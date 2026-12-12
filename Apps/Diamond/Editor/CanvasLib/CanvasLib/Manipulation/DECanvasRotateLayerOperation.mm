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

#import "DECanvasRotateLayerOperation.h"

#import <EditorAnalytics/DEAnalytics.h>
#import <EditorAnalytics/DEFalcoAnalytics.h>
#import <EditorUtils/DECanvasValues.h>
#import <Model/DEPortBindingModel.h>

#import "DECanvasLayerModel.h"
#import "DECanvasLayerState.h"
#import "DECanvasLayerValues.h"
#import "DECanvasTooltipInfo.h"
#import "DELayerRotateGestureRecognizer.h"

@implementation DECanvasRotateLayerOperation {
  CGFloat _lastRotation;
}

- (BOOL)allowsEditingOfMultipleLayers
{
  return NO;
}

- (void)beginOperationWithLayerModels:(NSArray<DECanvasLayerModel *> *)layerModels
                        initialStates:(NSArray<DECanvasLayerInitialState *> *)initialStates
                         gestureState:(DECanvasGestureState *)gestureState
                               handle:(DELayerHandle)handle
                         canvasValues:(id<DECanvasValues>)values
                            zoomScale:(CGFloat)zoomScale
{
  _lastRotation = gestureState.rotation;
}

- (DEManipulationConstraints)manipulationConstraintsWithInitialState:(DECanvasLayerInitialState *)initialState
                                                           spaceDown:(BOOL)spaceDown
{
  const BOOL rotationIsBound =
    [initialState.model.rotationProperty.bindingModel componentBound:2]; // only care about z-rotation
  return (DEManipulationConstraints) {.canModifyOriginX = false,
                                      .canModifyOriginY = false,
                                      .canModifyWidth = false,
                                      .canModifyHeight = false,
                                      .canModifyRotation = !rotationIsBound};
}

- (BOOL)isSnappingAllowedForInitialState:(DECanvasLayerInitialState *)initialState
{
  return YES;
}

- (DECanvasLayerUpdatedState *)performOperationWithGestureState:(DECanvasGestureState *)gestureState
                                                   initialState:(DECanvasLayerInitialState *)initialState
                                                      lastState:(DECanvasLayerUpdatedState *)lastState
                                                      spaceDown:(BOOL)spaceDown
{
  DEFloat rotationDiff = gestureState.rotation - _lastRotation;
  _lastRotation = gestureState.rotation;
  CATransform3D rotated = CATransform3DRotate(lastState.transform, rotationDiff, 0, 0, 1);
  return [lastState stateWithTransform:rotated];
}

- (DECanvasTooltipInfo *)tooltipInfoAfterOperationWithValues:(DECanvasLayerValues *)calculatedValues
{
  return [DECanvasTooltipInfo newWithZRotation:calculatedValues.rotation.z];
}

- (void)trackAnalyticsEvent
{
  [[DEAnalytics sharedAnalytics] trackEventWithName:DEAnalyticsEvent.RotatedLayer userInfo:@{}];
  [[DEFalcoAnalytics sharedAnalytics] logRotatedLayer];
}

@end
