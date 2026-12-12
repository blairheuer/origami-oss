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

#import "DECanvasResizeLayerOperation.h"

#import <tuple>

#import <EditorAnalytics/DEAnalytics.h>
#import <EditorAnalytics/DEFalcoAnalytics.h>
#import <EditorUtils/DECanvasValues.h>
#import <Model/DEPortBindingModel.h>
#import <Model/DEPortEditorData.h>
#import <Model/DEPortModel.h>
#import <Renderer/DRRenderer.h>
#import <Utils/NSEvent+DAdditions.h>

#import "DECanvasGuidesModel.h"
#import "DECanvasLayerModel.h"
#import "DECanvasLayerState.h"
#import "DECanvasLayerValues.h"
#import "DECanvasTooltipInfo.h"
#import "DELayerResizeGestureRecognizer.h"
#import "DELayerResizing.h"

@implementation DECanvasResizeLayerOperation {
  DELayerHandle _initialHandle;
  DELayerHandle _currentHandle;

  CGFloat _zoomScale;

  BOOL _calculatedRatio;
  CGFloat _ratio;
}

- (BOOL)allowsEditingOfMultipleLayers
{
  return NO;
}

- (DEManipulationConstraints)manipulationConstraintsWithInitialState:(DECanvasLayerInitialState *)initialState
                                                           spaceDown:(BOOL)spaceDown
{
  const BOOL widthIsBound = [initialState.model.sizeProperty.bindingModel componentBound:0];
  const BOOL heightIsBound = [initialState.model.sizeProperty.bindingModel componentBound:1];
  const BOOL xIsBound = [initialState.model.positionProperty.bindingModel componentBound:0];
  const BOOL yIsBound = [initialState.model.positionProperty.bindingModel componentBound:1];
  const BOOL canModifyWidth =
    !(_currentHandle == DELayerHandleTopCenter || _currentHandle == DELayerHandleBottomCenter || widthIsBound);
  const BOOL canModifyHeight =
    !(_currentHandle == DELayerHandleMidLeft || _currentHandle == DELayerHandleMidRight || heightIsBound);
  const BOOL shouldKeepAspectRatio = [self shouldKeepAspectRatio:initialState];

  return (DEManipulationConstraints) {
    .canModifyOriginX = !xIsBound &&
      (_currentHandle == DELayerHandleTopLeft || _currentHandle == DELayerHandleMidLeft ||
       _currentHandle == DELayerHandleBottomLeft),
    .canModifyOriginY = !yIsBound &&
      (_currentHandle == DELayerHandleTopLeft || _currentHandle == DELayerHandleTopCenter ||
       _currentHandle == DELayerHandleTopRight),
    .canModifyWidth = canModifyWidth || (canModifyHeight && shouldKeepAspectRatio && !widthIsBound),
    .canModifyHeight = canModifyHeight || (canModifyWidth && shouldKeepAspectRatio && !heightIsBound),
    .canModifyRotation = false};
}

- (BOOL)isSnappingAllowedForInitialState:(DECanvasLayerInitialState *)initialState
{
  return ![self shouldKeepAspectRatio:initialState];
}

- (void)beginOperationWithLayerModels:(NSArray<DECanvasLayerModel *> *)layerModels
                        initialStates:(NSArray<DECanvasLayerInitialState *> *)initialStates
                         gestureState:(DECanvasGestureState *)gestureState
                               handle:(DELayerHandle)handle
                         canvasValues:(id<DECanvasValues>)values
                            zoomScale:(CGFloat)zoomScale
{
  _initialHandle = handle;
  _currentHandle = handle;
  _zoomScale = zoomScale;
}

- (DECanvasLayerUpdatedState *)performOperationWithGestureState:(DECanvasGestureState *)gestureState
                                                   initialState:(DECanvasLayerInitialState *)initialState
                                                      lastState:(DECanvasLayerUpdatedState *)lastState
                                                      spaceDown:(BOOL)spaceDown
{
  // Capture these here so they don't change during our gesture
  BOOL maintainAspect = [self shouldKeepAspectRatio:initialState];
  BOOL mirrorResize = shouldMirrorResize();

  CGRect finalRect;

  std::tie(finalRect, _currentHandle) =
    [DELayerResizing rectForResizingBoundingRect:initialState.boundingRect
                                  draggingHandle:_initialHandle
                                              to:gestureState.translation
                                  maintainAspect:maintainAspect
                                    mirrorResize:mirrorResize
                                        rotation:initialState.rotation
                                           pivot:{initialState.pivot.x, initialState.pivot.y}
                                           scale:{initialState.scale.x, initialState.scale.y}
                                       zoomScale:_zoomScale];

  return [initialState stateWithBoundingRect:finalRect];
}

- (DECanvasTooltipInfo *)tooltipInfoAfterOperationWithValues:(DECanvasLayerValues *)calculatedValues
{
  return [DECanvasTooltipInfo newWithSize:calculatedValues.size];
}

- (BOOL)shouldKeepAspectRatio:(DECanvasLayerInitialState *)initialState
{
  // Shift pressed
  return NSApp.currentEvent.shiftIsDown || initialState.model.sizeProperty.layerPort.editorData.aspectRatioConstrained;
}

static BOOL shouldMirrorResize()
{
  // When option is pressed we want to resize from both edges
  return NSApp.currentEvent.optionIsDown;
}

- (void)trackAnalyticsEvent
{
  [[DEAnalytics sharedAnalytics] trackEventWithName:DEAnalyticsEvent.ResizedLayer userInfo:@{}];
  [[DEFalcoAnalytics sharedAnalytics] logResizedLayer];
}

@end
