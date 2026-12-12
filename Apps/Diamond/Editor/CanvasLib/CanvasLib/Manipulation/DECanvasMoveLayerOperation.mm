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

#import "DECanvasMoveLayerOperation.h"

#import <EditorAnalytics/DEAnalytics.h>
#import <EditorAnalytics/DEFalcoAnalytics.h>
#import <EditorLib/DELayout.h>
#import <EditorUtils/DECanvasValues.h>
#import <Model/DEPortBindingModel.h>
#import <Utils/CGGeometry+DAdditions.h>
#import <Utils/NSEvent+DAdditions.h>

#import "DECanvasLayerModel.h"
#import "DECanvasLayerState.h"
#import "DECanvasLayerValues.h"
#import "DECanvasTooltipInfo.h"

static CGFloat const kDECanvasMoveAxisChangeAmount = 200.f;

typedef NS_ENUM(NSUInteger, DECanvasMoveAxis) {
  DECanvasMoveAxisAll,
  DECanvasMoveAxisHorizontal,
  DECanvasMoveAxisVertical,
};

@implementation DECanvasMoveLayerOperation {
  BOOL _showOffsetTooltip;
  CGPoint _translation;
  CGPoint _initialPosition;
  DECanvasMoveAxis _axis;
  BOOL _allowAxisLock;
}

- (instancetype)initWithSupportOfAxisLock:(BOOL)axisLock
{
  self = [super init];
  if (!self) {
    return nil;
  }

  _allowAxisLock = axisLock;

  return self;
}

+ (instancetype)moveLayerOperationSupportsAxisLock:(BOOL)axisLock
{
  return [[DECanvasMoveLayerOperation alloc] initWithSupportOfAxisLock:axisLock];
}

- (BOOL)allowsEditingOfMultipleLayers
{
  return YES;
}

- (void)beginOperationWithLayerModels:(NSArray<DECanvasLayerModel *> *)layerModels
                        initialStates:(NSArray<DECanvasLayerInitialState *> *)initialStates
                         gestureState:(DECanvasGestureState *)gestureState
                               handle:(DELayerHandle)handle
                         canvasValues:(id<DECanvasValues>)values
                            zoomScale:(CGFloat)zoomScale
{
  // When dragging multiple layers we want to show the tooltip as an offset
  _showOffsetTooltip = initialStates.count > 1;
  _axis = DECanvasMoveAxisAll;
  _initialPosition = gestureState.translation;
}

- (DEManipulationConstraints)manipulationConstraintsWithInitialState:(DECanvasLayerInitialState *)initialState
                                                           spaceDown:(BOOL)spaceDown
{
  const BOOL xIsBound = [initialState.model.positionProperty.bindingModel componentBound:0];
  const BOOL yIsBound = [initialState.model.positionProperty.bindingModel componentBound:1];
  return (DEManipulationConstraints) {.canModifyOriginX = !xIsBound,
                                      .canModifyOriginY = !yIsBound,
                                      .canModifyWidth = false,
                                      .canModifyHeight = false,
                                      .canModifyRotation = false};
}

- (BOOL)isSnappingAllowedForInitialState:(DECanvasLayerInitialState *)initialState
{
  return YES;
}

- (DECanvasLayerUpdatedState *)performOperationWithGestureState:(DECanvasGestureState *)gestureState
                                                   initialState:(DECanvasLayerInitialState *)initialState
                                                      lastState:(DECanvasLayerInitialState *)lastState
                                                      spaceDown:(BOOL)spaceDown
{
  _translation = gestureState.translation;
  CGPoint offsetFromInitial = _translation - _initialPosition;
  if (shouldLockAxis() && _allowAxisLock) {
    // See which way we should constrain our axis
    if (_axis == DECanvasMoveAxisAll) {
      // Default to whichever axis has the most translation
      if (fabs(_translation.x) > fabs(_translation.y)) {
        _axis = DECanvasMoveAxisHorizontal;
      } else {
        _axis = DECanvasMoveAxisVertical;
      }
    } else if (_axis == DECanvasMoveAxisHorizontal) {
      if (fabs(offsetFromInitial.y) > kDECanvasMoveAxisChangeAmount) {
        _axis = DECanvasMoveAxisVertical;
        _initialPosition = _translation;
      }
    } else if (_axis == DECanvasMoveAxisVertical) {
      if (fabs(offsetFromInitial.x) > kDECanvasMoveAxisChangeAmount) {
        _axis = DECanvasMoveAxisHorizontal;
        _initialPosition = _translation;
      }
    }
  } else {
    _axis = DECanvasMoveAxisAll;
  }

  if (_axis == DECanvasMoveAxisVertical) {
    // Remove horizontal translation
    _translation.x = 0;
  } else if (_axis == DECanvasMoveAxisHorizontal) {
    // Remove vertical translation
    _translation.y = 0;
  }

  CGAffineTransform transform = CGAffineTransformMakeTranslation(_translation.x, _translation.y);
  CGRect boundingRect = CGRectApplyAffineTransform(initialState.boundingRect, transform);

  return [initialState stateWithBoundingRect:boundingRect];
}

- (DECanvasTooltipInfo *)tooltipInfoAfterOperationWithValues:(DECanvasLayerValues *)calculatedValues
{
  if (_showOffsetTooltip) {
    return [DECanvasTooltipInfo newWithPositionOffset:{_translation.x, _translation.y}];
  } else {
    return [DECanvasTooltipInfo newWithPosition:{calculatedValues.position.x, calculatedValues.position.y}];
  }
}

static BOOL shouldLockAxis()
{
  // Shift pressed
  return NSApp.currentEvent.shiftIsDown;
}

- (void)trackAnalyticsEvent
{
  [[DEAnalytics sharedAnalytics] trackEventWithName:DEAnalyticsEvent.MovedLayer userInfo:@{}];
  [[DEFalcoAnalytics sharedAnalytics] logMovedLayer];
}

@end
