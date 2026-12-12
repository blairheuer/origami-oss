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

#import "DECanvasResizeAndMoveLayerOperation.h"

#import <EditorAnalytics/DEAnalytics.h>
#import <EditorAnalytics/DEFalcoAnalytics.h>
#import <EditorLib/DELayout.h>
#import <EditorUtils/DECanvasValues.h>
#import <Model/DEPortEditorData.h>
#import <Model/DEPortModel.h>
#import <Utils/CGGeometry+DAdditions.h>
#import <Utils/NSEvent+DAdditions.h>

#import "DECanvasLayerModel.h"
#import "DECanvasLayerState.h"
#import "DECanvasLayerValues.h"
#import "DECanvasTooltipInfo.h"
#import "DELayerResizing.h"

@implementation DECanvasResizeAndMoveLayerOperation {
  CGPoint _translation;

  CGRect _initialMovingRect;
  CGRect _initialResizingRect;
  CGPoint _initialMovingPosition;
  CGPoint _initialResizingPosition;

  DELayerHandle _initialHandle;
  DELayerHandle _currentHandle;
  CGPoint _dragOriginAnchor;

  CGFloat _zoomScale;
  BOOL _isMoving;
}

- (BOOL)allowsEditingOfMultipleLayers
{
  return NO;
}

- (DEManipulationConstraints)manipulationConstraintsWithInitialState:(DECanvasLayerInitialState *)initialState
                                                           spaceDown:(BOOL)spaceDown
{
  const bool modifyOrigin = static_cast<bool>(spaceDown);
  const bool modifySize = !modifyOrigin;

  return (DEManipulationConstraints) {.canModifyOriginX = modifyOrigin,
                                      .canModifyOriginY = modifyOrigin,
                                      .canModifyWidth = modifySize,
                                      .canModifyHeight = modifySize,
                                      .canModifyRotation = false};
}

- (void)beginOperationWithLayerModels:(NSArray<DECanvasLayerModel *> *)layerModels
                        initialStates:(NSArray<DECanvasLayerInitialState *> *)initialStates
                         gestureState:(DECanvasGestureState *)gestureState
                               handle:(DELayerHandle)handle
                         canvasValues:(id<DECanvasValues>)values
                            zoomScale:(CGFloat)zoomScale
{
  _initialHandle = handle;
  _zoomScale = zoomScale;

  _initialMovingRect = initialStates.firstObject.boundingRect;
  _initialResizingRect = _initialMovingRect;

  _initialMovingPosition = CGPointZero;
  _initialResizingPosition = CGPointZero;
  _isMoving = NO;
}

- (BOOL)isSnappingAllowedForInitialState:(DECanvasLayerInitialState *)initialState
{
  return ![self shouldKeepAspectRatio:initialState];
}

- (DECanvasLayerUpdatedState *)performOperationWithGestureState:(DECanvasGestureState *)gestureState
                                                   initialState:(DECanvasLayerInitialState *)initialState
                                                      lastState:(DECanvasLayerInitialState *)lastState
                                                      spaceDown:(BOOL)spaceDown
{
  _translation = gestureState.translation;

  if (!spaceDown) {
    BOOL maintainAspect = [self shouldKeepAspectRatio:initialState];
    _isMoving = NO;
    CGRect boundingRect;
    CGPoint deltaTranslation = _translation - _initialResizingPosition;

    DELayerHandle currentHandle;
    std::tie(boundingRect, currentHandle) =
      [DELayerResizing rectForResizingBoundingRect:_initialResizingRect
                                    draggingHandle:_initialHandle
                                                to:deltaTranslation
                                    maintainAspect:maintainAspect
                                      mirrorResize:NO
                                          rotation:initialState.rotation
                                             pivot:{initialState.pivot.x, initialState.pivot.y}
                                             scale:{initialState.scale.x, initialState.scale.y}
                                         zoomScale:_zoomScale];

    _initialMovingPosition = gestureState.translation;
    _initialMovingRect = boundingRect;
    return [initialState stateWithBoundingRect:boundingRect];
  } else {
    _isMoving = YES;
    _initialResizingPosition = gestureState.translation;
    CGPoint deltaTranslation = _translation - _initialMovingPosition;

    CGAffineTransform transform =
      CGAffineTransformMakeTranslation(deltaTranslation.x / _zoomScale, -deltaTranslation.y / _zoomScale);
    CGRect boundingRect = CGRectApplyAffineTransform(_initialMovingRect, transform);
    _initialResizingRect = boundingRect;
    return [initialState stateWithBoundingRect:boundingRect];
  }
}

- (DECanvasTooltipInfo *)tooltipInfoAfterOperationWithValues:(DECanvasLayerValues *)calculatedValues
{
  if (_isMoving) {
    return [DECanvasTooltipInfo newWithPosition:{calculatedValues.position.x, calculatedValues.position.y}];
  } else {
    return [DECanvasTooltipInfo newWithSize:calculatedValues.size];
  }
}

- (BOOL)shouldKeepAspectRatio:(DECanvasLayerInitialState *)initialState
{
  // Shift pressed
  return NSApp.currentEvent.shiftIsDown || initialState.model.sizeProperty.layerPort.editorData.aspectRatioConstrained;
}

- (void)trackAnalyticsEvent
{
  [[DEAnalytics sharedAnalytics] trackEventWithName:DEAnalyticsEvent.ResizedLayer userInfo:@{}];
  [[DEFalcoAnalytics sharedAnalytics] logResizedLayer];
}

@end
