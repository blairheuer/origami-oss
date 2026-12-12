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

#import "DECanvasManipulator.h"

#import <DEReportObjC/DEReportObjC.h>
#import <EditorLib/DELayout.h>
#import <EditorUtils/DECanvasValues.h>
#import <Model/DEPortModel.h>
#import <Model/DEValue.h>
#import <DiamondPreferences/DEPreferences.h>
#import <Utils/CGGeometry+DAdditions.h>
#import <Utils/NSArray+DAdditions.h>
#import <Utils/NSEvent+DAdditions.h>
#import <ViewUtils/DEGraphicsUtils.h>
#import <diamond/foundation/dmath.h>
#import <diamond/foundation/types.h>

#import "DECanvasEditingLayerInfo.h"
#import "DECanvasGuidesModel.h"
#import "DECanvasLayerModel.h"
#import "DECanvasLayerState.h"
#import "DECanvasLayerValues.h"
#import "DECanvasManipulationInfo.h"
#import "DECanvasManipulationOperation.h"

@implementation DECanvasManipulator {
  // Inputs
  NSArray<DECanvasLayerModel *> *_models;
  id<DECanvasManipulationOperation> _operation;
  id<DECanvasValues> _valuesProvider;
  DELayerHandle _handle;
  CGRect _boundingRect;
  DEIdentifier _canvasState;
  CGFloat _zoomScale;
  CGFloat _screenScale;

  // Snapping
  NSArray<DESnappingGuide *> *_staticGuides;
  // We keep track of this so we can return the aligned guides back to the UI
  DECanvasSnapResult *_lastSnapResult;

  DECanvasTooltipInfo *_tooltipInfo;

  // Will hold state with our union bounding rect and an identity transform
  DECanvasLayerInitialState *_initialUnionState;
  DECanvasLayerUpdatedState *_currentUnionState;
  // Will hold the initial states of our selected models
  NSArray<DECanvasLayerInitialState *> *_initialStates;

  BOOL _hasBegun;
}

+ (instancetype)newWithManipulationInfo:(DECanvasManipulationInfo *)info
                              operation:(id<DECanvasManipulationOperation>)operation
                                 handle:(DELayerHandle)handle
                                 values:(id<DECanvasValues>)values
                           staticGuides:(NSArray<DESnappingGuide *> *)staticGuides
                            canvasState:(DEIdentifier)canvasState
                      capHeightBaseline:(BOOL)capHeightBaseline
                              zoomScale:(CGFloat)zoomScale
                      deviceScreenScale:(CGFloat)screenScale
{
  DECanvasManipulator *manipulator = [[self alloc] init];
  if (!manipulator) {
    return nil;
  }

  NSArray<DECanvasLayerModel *> *models = info.layers;

  if (info.manipulatedLayerIdentifier != DEIdentifierInvalid) {
    // This means we're just manipulating one layer out of (maybe) a set of selected layers
    // We can filter our models now to make this easier on us
    models = [models filter:^BOOL(DECanvasLayerModel *obj) {
      return obj.identifier == info.manipulatedLayerIdentifier;
    }];
  }

  manipulator->_models = [models copy];
  manipulator->_initialStates = [models map:^id(DECanvasLayerModel *obj) {
    DECanvasEditingLayerInfo *layerInfo = info.editingInfo[@(obj.identifier)];

    // Round initial position/size so that our rounding of manipulations will snap to the grid properly
    // and in sync with position and size instead of wiggling as one rounds before the other.

    // Round position down to match roundRectToPoints
    DEFloatVec3 roundedPosition = {
      floor(layerInfo.position.x),
      floor(layerInfo.position.y),
      layerInfo.position.z,
    };

    DEValue *size = [values valueForCanvasProperty:obj.sizeProperty];

    // NOTE: Use the boundingRect instead of textBoundingRect, even if in capHeightBaseline because
    // any manual sizing of the text layer will bring it out of capHeightBaseline sizing.
    const CGRect boundingRect = roundRectToPoints(layerInfo.boundingRect);
    return [DECanvasLayerInitialState stateWithLayerModel:obj
                                             boundingRect:boundingRect
                                                transform:layerInfo.layerTransform
                                                 position:roundedPosition
                                                     size:size
                                                 rotation:layerInfo.rotation
                                                   anchor:layerInfo.anchor
                                                    pivot:layerInfo.pivot
                                                    scale:layerInfo.scale];
  }];
  manipulator->_operation = operation;
  manipulator->_handle = handle;
  manipulator->_boundingRect = info.unionBoundingRect;
  manipulator->_valuesProvider = values;
  manipulator->_canvasState = canvasState;
  manipulator->_zoomScale = zoomScale;
  manipulator->_screenScale = screenScale;
  manipulator->_staticGuides = staticGuides;

  return manipulator;
}

- (void)updateWithGestureState:(DECanvasGestureState *)state spaceDown:(BOOL)spaceDown
{
  // Is this gesture done?
  if (state.recognizerState == NSGestureRecognizerStateEnded ||
      state.recognizerState == NSGestureRecognizerStateCancelled) {
    self->_finishedManipulating = YES;
    // No point in continuing here
    return;
  }

  // Handle as multiple layers if the operator supports multiple and we have multiple.
  BOOL handleAsMultipleLayers = _operation.allowsEditingOfMultipleLayers && _initialStates.count > 1;

  // Some manipulations may take a few frames to start, so we cannot just check for NSGestureRecognizerStateBegan,
  // but rather just want to start the first time we get called.
  if (!_hasBegun) {
    _hasBegun = YES;
    // Initialize our operation
    [_operation beginOperationWithLayerModels:_models
                                initialStates:_initialStates
                                 gestureState:state
                                       handle:_handle
                                 canvasValues:_valuesProvider
                                    zoomScale:_zoomScale];

    // Give our 2 operations a chance to initialize as well
    if (handleAsMultipleLayers) {
      [self _beginMultipleLayerOperationWithGestureState:state];
    } else {
      [self _beginIndividualLayerOperationWithGestureState:state];
    }
  }

  // Delegate to the appropriate update method, based on behavior
  if (handleAsMultipleLayers) {
    [self _updateMultipleLayerOperationWithGestureState:state];
  } else {
    [self _updateIndividualLayerOperationWithGestureState:state spaceDown:spaceDown];
  }
}

#pragma mark - Manipulating Multiple Layers

// Methods for operations that can manipulate multiple layers (e.g drag)
- (void)_beginMultipleLayerOperationWithGestureState:(DECanvasGestureState *)gestureState
{
  // Create a union state, most of these properties won't matter, we just care about the bounding rect
  _initialUnionState = [DECanvasLayerInitialState stateWithUnionBoundingRect:_boundingRect];
  _currentUnionState = [_initialUnionState stateWithBoundingRect:_boundingRect];
}

- (void)_updateMultipleLayerOperationWithGestureState:(DECanvasGestureState *)gestureState
{
  if (gestureState.recognizerState == NSGestureRecognizerStateChanged) {
    _currentUnionState = [_operation performOperationWithGestureState:gestureState
                                                         initialState:_initialUnionState
                                                            lastState:_currentUnionState
                                                            spaceDown:NO];
    if (!_currentUnionState) {
      return;
    }

    // Snap this rect if we need to
    CGRect snappedRect = _currentUnionState.boundingRect;

    const DEManipulationConstraints manipulationConstraints =
      [_operation manipulationConstraintsWithInitialState:_initialUnionState spaceDown:NO];
    if (shouldSnap() && [_operation isSnappingAllowedForInitialState:_initialUnionState]) {
      // Perform the actual snapping - we don't need to transform this rect as it's just snapping the union bounding rect
      _lastSnapResult = [DECanvasGuidesModel alignRectWithGuides:_currentUnionState.boundingRect
                                                       zoomScale:_zoomScale
                                                   rectTransform:nil
                                                   rectNormalize:nil
                                                    guidesToSnap:_staticGuides
                                         manipulationConstraints:manipulationConstraints];

      snappedRect = _lastSnapResult.alignedRect;
    } else {
      _lastSnapResult = [DECanvasSnapResult nullSnapResultWithManipulationConstraints:manipulationConstraints
                                                                  allGuidesConsidered:_staticGuides];
    }

    // By default, we will position everything, unless we snapped on it
    BOOL shouldRoundPositionX = !_lastSnapResult.snappedPositionX;
    BOOL shouldRoundPositionY = !_lastSnapResult.snappedPositionY;

    // Work out the offset and apply this state to all our layers
    CGPoint offset = snappedRect.origin - _initialUnionState.boundingRect.origin;
    CGAffineTransform transform = CGAffineTransformMakeTranslation(offset.x, offset.y);

    // Offset each layer state and apply the result
    _currentState = [_initialStates map:^id(DECanvasLayerInitialState *obj) {
      // Calculate our values and apply our new state
      DECanvasLayerUpdatedState *newState =
        [obj stateWithBoundingRect:CGRectApplyAffineTransform(obj.boundingRect, transform)];

      DECanvasLayerValues *values = [DECanvasLayerValues layerValuesForState:newState
                                                                  snapResult:self->_lastSnapResult
                                                                 screenScale:self->_screenScale
                                                        shouldRoundPositionX:shouldRoundPositionX
                                                        shouldRoundPositionY:shouldRoundPositionY
                                                        shouldRoundSizeWidth:YES
                                                       shouldRoundSizeHeight:YES
                                                   rotationRoundingPrecision:rotationPrecision()];
      [self _applyState:newState layerValues:values values:self->_valuesProvider];

      // Update our tooltip
      self->_tooltipInfo = [self->_operation tooltipInfoAfterOperationWithValues:values];

      return newState;
    }];
  }
}

#pragma mark - Manipulating Individual Layers

// Methods for operations that can manipulate single layers (e.g. resize, rotate)
- (void)_beginIndividualLayerOperationWithGestureState:(DECanvasGestureState *)gestureState
{
}

- (void)_updateIndividualLayerOperationWithGestureState:(DECanvasGestureState *)gestureState spaceDown:(BOOL)spaceDown
{
  if (gestureState.recognizerState == NSGestureRecognizerStateChanged) {
    NSMutableArray *newStates = [NSMutableArray array];
    for (NSUInteger i = 0; i < _initialStates.count; i++) {
      DECanvasLayerInitialState *initial = _initialStates[i];
      // Default our current state to be the initial state so we don't pass nil the first time
      DECanvasLayerUpdatedState *current = [initial stateWithBoundingRect:initial.boundingRect];

      // Sanity check in case an operation returns a nil current state
      if (i < _currentState.count) {
        current = _currentState[i];
      }
      DECanvasLayerUpdatedState *newState = [_operation performOperationWithGestureState:gestureState
                                                                            initialState:initial
                                                                               lastState:current
                                                                               spaceDown:spaceDown];
      if (!newState) {
        continue;
      }

      DEManipulationConstraints manipulationConstraints =
        [_operation manipulationConstraintsWithInitialState:initial spaceDown:spaceDown];
      if (shouldSnap() && [_operation isSnappingAllowedForInitialState:initial]) {
        // Perform the actual snapping
        _lastSnapResult = [DECanvasGuidesModel alignRectWithGuides:newState.boundingRect
          zoomScale:_zoomScale
          rectTransform:^CGRect(CGRect r) {
            return scaleRect(r, initial.scale, initial.pivot);
          }
          rectNormalize:^CGRect(CGRect r) {
            auto invertedScale = diamond::engine::FloatVec3Zero;
            if (initial.scale.x == 0) {
              DECReportMustFix(@"Initial scale.x should not be 0.");
            } else {
              invertedScale.x = 1 / initial.scale.x;
            }
            if (initial.scale.y == 0) {
              DECReportMustFix(@"Initial scale.y should not be 0.");
            } else {
              invertedScale.y = 1 / initial.scale.y;
            }
            if (initial.scale.z == 0) {
              DECReportMustFix(@"Initial scale.z should not be 0.");
            } else {
              invertedScale.z = 1 / initial.scale.z;
            }
            return scaleRect(r, invertedScale, initial.pivot);
          }
          guidesToSnap:_staticGuides
          manipulationConstraints:manipulationConstraints];
      } else {
        _lastSnapResult = [DECanvasSnapResult nullSnapResultWithManipulationConstraints:manipulationConstraints
                                                                    allGuidesConsidered:_staticGuides];
      }

      // Push our new state (we want to do this before updating with the snap result)
      [newStates addObject:newState];

      // Apply our snap result
      if (_lastSnapResult.wasSnappingAttempted && _lastSnapResult.guidesThatSnapped.count > 0) {
        newState = [newState stateWithBoundingRect:_lastSnapResult.alignedRect];
      }

      newState = [newState stateWithManipulationConstraints:manipulationConstraints];

      // By default, we will round everything, unless we snapped on it
      BOOL shouldRoundPositionX = !_lastSnapResult.snappedPositionX;
      BOOL shouldRoundPositionY = !_lastSnapResult.snappedPositionY;
      BOOL shouldRoundSizeWidth = !_lastSnapResult.snappedSizeWidth;
      BOOL shouldRoundSizeHeight = !_lastSnapResult.snappedSizeHeight;

      // Apply the state
      DECanvasLayerValues *values = [DECanvasLayerValues layerValuesForState:newState
                                                                  snapResult:self->_lastSnapResult
                                                                 screenScale:self->_screenScale
                                                        shouldRoundPositionX:shouldRoundPositionX
                                                        shouldRoundPositionY:shouldRoundPositionY
                                                        shouldRoundSizeWidth:shouldRoundSizeWidth
                                                       shouldRoundSizeHeight:shouldRoundSizeHeight
                                                   rotationRoundingPrecision:rotationPrecision()];
      [self _applyState:newState layerValues:values values:_valuesProvider];

      // Update our tooltip
      _tooltipInfo = [_operation tooltipInfoAfterOperationWithValues:values];
    }
    _currentState = newStates;
  }
}

- (void)_applyState:(DECanvasLayerUpdatedState *)state
        layerValues:(DECanvasLayerValues *)layerValues
             values:(id<DECanvasValues>)values
{
  DECanvasLayerModel *model = state.initialState.model;

  // Set our values
  if (layerValues.positionChanged) {
    [values setValue:[DEValue valueWithFloatVec3:layerValues.position] forCanvasProperty:model.positionProperty];
  }
  if (layerValues.sizeChanged) {
    [values setValue:layerValues.size forCanvasProperty:model.sizeProperty];
  }
  if (layerValues.rotationChanged) {
    [values setValue:[DEValue valueWithFloatVec3:layerValues.rotation] forCanvasProperty:model.rotationProperty];
  }
}

#pragma mark - Outputs

- (DECanvasTooltipInfo *)tooltipInfo
{
  return _tooltipInfo;
}

- (NSArray<DESnappingGuide *> *)alignedGuides
{
  return _lastSnapResult.guidesThatSnapped;
}

#pragma mark - Helpers

static BOOL shouldSnap()
{
  // We don't want to snap when command is pressed
  return !NSApp.currentEvent.commandIsDown;
}

static CGFloat rotationPrecision()
{
  return NSApp.currentEvent.shiftIsDown ? 15.f : 0.1f;
}

static CGRect scaleRect(CGRect rect, DEFloatVec3 scale, DEFloatVec3 pivot)
{
  CGSize scaledSize = CGSizeMake(rect.size.width * scale.x, rect.size.height * scale.y);
  rect.origin = (CGPoint) {
    rect.origin.x + ((rect.size.width - scaledSize.width) * pivot.x),
    rect.origin.y + ((rect.size.height - scaledSize.height) * pivot.y),
  };
  rect.size = scaledSize;
  return rect;
}

@end
