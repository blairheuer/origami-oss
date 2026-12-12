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

#ifndef DE_DECanvasManipulationOperation_h
#define DE_DECanvasManipulationOperation_h

#import <map>

#import <EditorLib/DECanvasGestureState.h>
#import <EditorLib/DELayerHandle.h>
#import <Model/DEIdentifier.h>

@class DECanvasLayerInitialState;
@class DECanvasLayerModel;
@class DECanvasLayerUpdatedState;
@class DECanvasLayerValues;
@class DECanvasTooltipInfo;
@protocol DECanvasValues;

typedef struct {
  bool canModifyOriginX = false, canModifyOriginY = false;
  bool canModifyWidth = false, canModifyHeight = false;
  bool canModifyRotation = false;
} DEManipulationConstraints;

/**
 Abstractly represents a visual manipulation operation for canvas
 This will be things like moving layers, resizing, rotating etc.
 */
@protocol DECanvasManipulationOperation <NSObject>

/// Return NO to only manipulate the last selected layer
- (BOOL)allowsEditingOfMultipleLayers;

/**
 Determines if snapping is allowed for this operation
 This method may be called multiple times during the lifetime of the operation
 */
- (BOOL)isSnappingAllowedForInitialState:(DECanvasLayerInitialState *)initialState;

/// This can be based on the current handle, which can change during the gesture. So we delegate to the operation for this
- (DEManipulationConstraints)manipulationConstraintsWithInitialState:(DECanvasLayerInitialState *)initialState
                                                           spaceDown:(BOOL)spaceDown;

/// We pass more information here so that operations can be smart about the tooltips or gestures
- (void)beginOperationWithLayerModels:(NSArray<DECanvasLayerModel *> *)layerModels
                        initialStates:(NSArray<DECanvasLayerInitialState *> *)initialStates
                         gestureState:(DECanvasGestureState *)gestureState
                               handle:(DELayerHandle)handle
                         canvasValues:(id<DECanvasValues>)values
                            zoomScale:(CGFloat)zoomScale;

/**
 Should return a new state after manipulating the existing state
 This method will be called for each of the DECanvasLayerModels being manipulated
 */
- (DECanvasLayerUpdatedState *)performOperationWithGestureState:(DECanvasGestureState *)gestureState
                                                   initialState:(DECanvasLayerInitialState *)initialState
                                                      lastState:(DECanvasLayerUpdatedState *)lastState
                                                      spaceDown:(BOOL)spaceDown;

/// This can return information to show to the user as the operation occurs. If nil then no tooltip will show
- (DECanvasTooltipInfo *)tooltipInfoAfterOperationWithValues:(DECanvasLayerValues *)calculatedValues;

/// This is used as a hook for analytics
- (void)trackAnalyticsEvent;

@end

#endif // DE_DECanvasManipulationOperation_h
