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

#import "DECanvasSelection.h"

#import <DEReportObjC/DEReportObjC.h>
#import <DesktopUIUtils/NSArray+DESelection.h>
#import <EditorModel/DEModel.h>
#import <Model/DELayer+Utils.h>
#import <Model/DELayerHierarchy.h>
#import <Model/DEPatchIndexPathModel.h>
#import <Model/DEPatchModel+Classifications.h>
#import <Model/DEPatchModel+Search.h>
#import <Utils/NSArray+DAdditions.h>
#import <diamond/foundation/builtins.h>

#import "DECanvasSelectionModel.h"

@implementation DECanvasSelection {
  DEIdentifier _selectionState;
  NSEventModifierFlags _modifierFlags;
  NSArray<NSNumber *> *_currentSelection;
  DEIdentifier _currentSelectionParent;
  DEPatchContainer *_currentContainer;

  BOOL _commandDown;
  BOOL _shiftDown;

  // Internal state. Certain selection actions can only be performed on mouse click or drag
  // but we still need to prepare them in mouse down so we need to keep track of a few things here
  NSArray<NSNumber *> *_layersToSelectOnFailedDrag;
  NSArray<NSNumber *> *_selectionAtStartOfPotentialDragSelect;
  DECanvasDragSelectionMode _dragSelectionMode;
  DECanvasSelectionModel *_mouseDownSelectionModel;
  BOOL _shouldPopSelectionParent;
  BOOL _shouldSelectContainer;
  DEIdentifier _layerToPromoteToSelectionParent;
}

+ (instancetype)newWithSelectionState:(DEIdentifier)selectionState
                          activeState:(DEIdentifier)activeState
                        modifierFlags:(NSEventModifierFlags)modifierFlags
                     currentSelection:(nullable NSArray<NSNumber *> *)currentSelection
               currentSelectionParent:(DEIdentifier)currentSelectionParent
                     currentContainer:(DEPatchContainer *)currentContainer
{
  DECanvasSelection *selection = [[self alloc] init];
  if (!selection) {
    return nil;
  }

  selection->_selectionState = selectionState;
  selection->_activeState = activeState;
  selection->_modifierFlags = modifierFlags;
  selection->_currentSelection = [currentSelection copy] ?: @[];
  selection->_currentSelectionParent = currentSelectionParent;
  selection->_currentContainer = currentContainer;

  selection->_commandDown = (modifierFlags & NSEventModifierFlagCommand) != 0;
  selection->_shiftDown = (modifierFlags & NSEventModifierFlagShift) != 0;

  return selection;
}

- (BOOL)isDeepSelecting
{
  return _commandDown;
}

- (DEIdentifier)hitTestParentForSelection
{
  if (self.isDeepSelecting) {
    return DEIdentifierInvalid;
  }

  return _currentSelectionParent;
}

- (DECanvasSelectionModel *)selectionModelForState:(DECanvasSelectionState)state
                            selectionComesFromRoot:(BOOL)selectionComesFromRoot
                               hitTestResultsArray:
                                 (nullable NSArray<NSArray<DEPatchIndexPathModel *> *> *)hitTestResultsArray
{
  switch (state) {
    case DECanvasSelectionStateMouseDown:
      return [self mouseDownSelectionModelWithHitTestResults:hitTestResultsArray.firstObject
                                      selectionComesFromRoot:selectionComesFromRoot];
    case DECanvasSelectionStateMouseDragged:
      return [self mouseDraggedSelectionModel];
    case DECanvasSelectionStateDragSelectionUpdated:
      return [self mouseDragSelectUpdatedSelectionModelWithHitTestResults:hitTestResultsArray];
    case DECanvasSelectionStateMouseClicked:
      return [self mouseClickedSelectionModel];
    case DECanvasSelectionStateKeyboardPopSelection:
    case DECanvasSelectionStateKeyboardPushSelection:
      return [DECanvasSelectionModel new];
    default:
      DE_SWITCH_UNEXPECTED_VALUE_REPORT_AND_ABORT(DECanvasSelectionState, state);
  }
}

- (DECanvasSelectionModel *)selectionModelForState:(DECanvasSelectionState)state
                                     selectedLayer:(nullable DELayer *)selectedLayer
{
  switch (state) {
    case DECanvasSelectionStateKeyboardPopSelection:
      return [self keyboardEscapeSelectionModel];
    case DECanvasSelectionStateKeyboardPushSelection:
      return [self keyboardPushSelectionModel:selectedLayer];
    case DECanvasSelectionStateMouseDown:
    case DECanvasSelectionStateMouseDragged:
    case DECanvasSelectionStateDragSelectionUpdated:
    case DECanvasSelectionStateMouseClicked:
    default:
      return [DECanvasSelectionModel new];
  }
}

#pragma mark - Models For States

- (DECanvasSelectionModel *)mouseDownSelectionModelWithHitTestResults:
                              (nullable NSArray<DEPatchIndexPathModel *> *)hitTestResults
                                               selectionComesFromRoot:(BOOL)selectionComesFromRoot
{
  // Outputs
  BOOL ableToStartDragSelecting = NO;
  BOOL ableToStartMovingLayers = NO;
  NSArray<NSNumber *> *layersToFocus;

  if (hitTestResults.count == 0) {
    // If we didn't hit anything then we can either select the current artboard or start dragging
    _shouldSelectContainer = YES;
    ableToStartDragSelecting = YES;
  } else {
    // Work out what model we should hit
    DEPatchInstance *modelToHit = [self _modelToHitFromHitTestAncestors:hitTestResults];

    // If we've moused down inside of our current selection parent in our current state then we are able to start drag selecting
    if (modelToHit.identifier == _currentSelectionParent) {
      _layersToSelectOnFailedDrag = @[ @(modelToHit.identifier) ];
      ableToStartDragSelecting = YES;
    } else {
      // If we hit a layer with identifier 0, then we want to select nothing, so pass nil to selection method.
      id selection = @(modelToHit.identifier);

      NSArray *newSelection = [_currentSelection de_modifiedUnorderedSelectionBySelecting:selection
                                                                        afterOldSelection:_currentSelection
                                                                        overrideSelection:self.isDeepSelecting
                                                                        withModifierFlags:_modifierFlags
                                                                            ignoreCommand:YES];

      if ([self _shouldPromoteSelectionToSelectionParent:modelToHit]) {
        _layerToPromoteToSelectionParent = modelToHit.identifier;
      }

      // If we've moused down on a layer in our selection then we can potentially transition into 2 states:
      // - The user could either drag, which would start moving the selected layers
      // - The user might click which would then select the hit tested layer, potentially updating the selection parent layer
      // We should wait and see what happens until we transition to either click or drag

      ableToStartDragSelecting |= _currentSelectionParent != DEIdentifierInvalid && self.isDeepSelecting;
      BOOL shouldPostponeSelection = ableToStartDragSelecting;
      for (DEPatchIndexPathModel *hit in hitTestResults) {
        if ([_currentSelection containsObject:@(hit.legacyPatchID)]) {
          shouldPostponeSelection = YES;
          break;
        }
      }

      BOOL mousedDownOnOurSelection = [newSelection containsObject:@(modelToHit.identifier)];
      ableToStartMovingLayers = mousedDownOnOurSelection;

      // If we clicked in the same state and we've hit at least one of the layers in our current selection then there
      // is a chance the user is going to drag move the layers so we postpone changing our selection in case of a drag gesture
      if ([self hitTestResults:hitTestResults includeAnyLayerInSelection:_currentSelection]) {
        shouldPostponeSelection = YES;
        ableToStartMovingLayers = YES;
      }

      DELayer *lca;
      if (selectionComesFromRoot && _currentSelection.firstObject) {
        lca = [_currentContainer.layerHierarchy findLowestCommonAncestorOfLayersWithIds:@[
          @(hitTestResults.firstObject.legacyPatchID),
          _currentSelection.firstObject
        ]];
      }

      if (shouldPostponeSelection) {
        _layersToSelectOnFailedDrag = [newSelection copy];
      } else {
        if (lca.identifier != DEIdentifierInvalid && selectionComesFromRoot) {
          DELayer *matchingChild =
            [lca.sublayers de_firstObjectPassingTest:^BOOL(DELayer *obj, NSUInteger idx, BOOL *stop) {
              for (DEPatchIndexPathModel *r in hitTestResults) {
                if (obj.identifier == r.legacyPatchID) {
                  return YES;
                }
              }
              return NO;
            }];
          layersToFocus = @[ @(matchingChild.identifier) ];
        } else {
          layersToFocus = newSelection;
        }
      }
    }
  }

  // Prepare some state for drag select and if we've begun clicking in an 'empty' area within our focus
  if (ableToStartDragSelecting) {
    _dragSelectionMode = DECanvasDragSelectionModeDefault;
    if (_shiftDown) {
      _dragSelectionMode = DECanvasDragSelectionModeToggle;
    } else if (_commandDown) {
      _dragSelectionMode = DECanvasDragSelectionModeSubtract;
    }

    if (_shiftDown || _commandDown) {
      _selectionAtStartOfPotentialDragSelect = [_currentSelection copy];
    } else {
      // Deselect all
      layersToFocus = @[];
    }
  }

  _mouseDownSelectionModel = [DECanvasSelectionModel newWithShouldPopSelectionParent:NO
                                                               shouldSelectContainer:(_activeState != _selectionState)
                                                            ableToStartDragSelecting:ableToStartDragSelecting
                                                     ableToStartMovingSelectedLayers:ableToStartMovingLayers
                                                                   dragSelectionMode:DECanvasDragSelectionModeDefault
                                                layerModelToPromoteToParentSelection:DEIdentifierInvalid
                                                                       layersToFocus:layersToFocus
                                                                        stateToFocus:_selectionState];
  return _mouseDownSelectionModel;
}

- (DECanvasSelectionModel *)mouseDraggedSelectionModel
{
  return
    [DECanvasSelectionModel newWithShouldPopSelectionParent:NO
                                      shouldSelectContainer:NO
                                   ableToStartDragSelecting:_mouseDownSelectionModel.ableToStartDragSelecting
                            ableToStartMovingSelectedLayers:_mouseDownSelectionModel.ableToStartMovingSelectedLayers
                                          dragSelectionMode:_dragSelectionMode
                       layerModelToPromoteToParentSelection:DEIdentifierInvalid
                                              layersToFocus:_layersToSelectOnFailedDrag
                                               stateToFocus:_selectionState];
}

- (DECanvasSelectionModel *)mouseDragSelectUpdatedSelectionModelWithHitTestResults:
  (NSArray<NSArray<DEPatchIndexPathModel *> *> *)hitTestResults
{
  NSArray<NSNumber *> *newSelection = [hitTestResults map:^id(NSArray<DEPatchIndexPathModel *> *hitTestLayers) {
    DEPatchInstance *toSelect = [self _modelToHitForDragSelectWithHitTestAncestors:hitTestLayers];
    if (toSelect) {
      return @(toSelect.identifier);
    }
    return nil;
  }];

  newSelection =
    [newSelection de_modifiedSelectionWithInitialSelection:_selectionAtStartOfPotentialDragSelect
                                           commandDragging:_dragSelectionMode == DECanvasDragSelectionModeSubtract
                                             shiftDragging:_dragSelectionMode == DECanvasDragSelectionModeToggle];

  return [DECanvasSelectionModel newWithShouldPopSelectionParent:NO
                                           shouldSelectContainer:NO
                                        ableToStartDragSelecting:NO
                                 ableToStartMovingSelectedLayers:NO
                                               dragSelectionMode:_dragSelectionMode
                            layerModelToPromoteToParentSelection:DEIdentifierInvalid
                                                   layersToFocus:newSelection
                                                    stateToFocus:_selectionState];
}

- (DECanvasSelectionModel *)mouseClickedSelectionModel
{
  // Order by importance of operation
  // - Select Artboard
  // - Promote selection to parent
  // - select layers if mouse down occurred over current selection
  if (_shouldSelectContainer) {
    return [DECanvasSelectionModel newWithShouldPopSelectionParent:NO
                                             shouldSelectContainer:YES
                                          ableToStartDragSelecting:NO
                                   ableToStartMovingSelectedLayers:NO
                                                 dragSelectionMode:DECanvasDragSelectionModeDefault
                              layerModelToPromoteToParentSelection:DEIdentifierInvalid
                                                     layersToFocus:nil
                                                      stateToFocus:_selectionState];
  } else if (_layerToPromoteToSelectionParent != DEIdentifierInvalid) {
    return [DECanvasSelectionModel newWithShouldPopSelectionParent:NO
                                             shouldSelectContainer:NO
                                          ableToStartDragSelecting:NO
                                   ableToStartMovingSelectedLayers:NO
                                                 dragSelectionMode:DECanvasDragSelectionModeDefault
                              layerModelToPromoteToParentSelection:_layerToPromoteToSelectionParent
                                                     layersToFocus:nil
                                                      stateToFocus:_selectionState];
  } else if (_layersToSelectOnFailedDrag != nil) {
    return [DECanvasSelectionModel newWithShouldPopSelectionParent:NO
                                             shouldSelectContainer:NO
                                          ableToStartDragSelecting:NO
                                   ableToStartMovingSelectedLayers:NO
                                                 dragSelectionMode:DECanvasDragSelectionModeDefault
                              layerModelToPromoteToParentSelection:DEIdentifierInvalid
                                                     layersToFocus:_layersToSelectOnFailedDrag
                                                      stateToFocus:_selectionState];
  }

  return [DECanvasSelectionModel new];
}

- (DECanvasSelectionModel *)keyboardEscapeSelectionModel
{
  return [DECanvasSelectionModel newWithShouldPopSelectionParent:YES
                                           shouldSelectContainer:NO
                                        ableToStartDragSelecting:NO
                                 ableToStartMovingSelectedLayers:NO
                                               dragSelectionMode:DECanvasDragSelectionModeDefault
                            layerModelToPromoteToParentSelection:DEIdentifierInvalid
                                                   layersToFocus:nil
                                                    stateToFocus:_selectionState];
}

- (DECanvasSelectionModel *)keyboardPushSelectionModel:(nullable DELayer *)selectedLayer
{
  DEIdentifier selectedID = DEIdentifierInvalid;
  if (selectedLayer) {
    selectedID = selectedLayer.identifier;
  }
  return [DECanvasSelectionModel newWithShouldPopSelectionParent:NO
                                           shouldSelectContainer:NO
                                        ableToStartDragSelecting:NO
                                 ableToStartMovingSelectedLayers:NO
                                               dragSelectionMode:DECanvasDragSelectionModeDefault
                            layerModelToPromoteToParentSelection:DEIdentifierInvalid
                                                   layersToFocus:@[ @(selectedID) ]
                                                    stateToFocus:_selectionState];
}

#pragma mark - Selection Helpers

- (NSArray<NSNumber *> *)hitTestLayerIdentifiersFromHitTestResults:(NSArray<DEPatchIndexPathModel *> *)hitTestLayers
{
  return [hitTestLayers map:^id(DEPatchIndexPathModel *obj) {
    return @(obj.legacyPatchID);
  }];
}

- (DEPatchInstance *)_modelToHitFromHitTestAncestors:(NSArray<DEPatchIndexPathModel *> *)hitTestResults
{
  NSArray<NSNumber *> *hitTestLayers = [self hitTestLayerIdentifiersFromHitTestResults:hitTestResults];
  NSArray<DEPatchInstance *> *patchModels = [_currentContainer findPatchesWithIdentifiers:hitTestLayers];

  if (self.isDeepSelecting) {
    return patchModels.firstObject;
  }

  // Try and find the shallowest object to hit
  return [patchModels.reverseObjectEnumerator.allObjects
           de_firstObjectPassingTest:^BOOL(DEPatchInstance *m, NSUInteger idx, BOOL *stop) {
             return [self _isLayerValidForHitTesting:m hitTestLayers:hitTestLayers];
           }]
    ?: patchModels.firstObject;
}

- (DEPatchInstance *)_modelToHitForDragSelectWithHitTestAncestors:(NSArray<DEPatchIndexPathModel *> *)hitTestResults
{
  NSArray<NSNumber *> *hitTestLayers = [self hitTestLayerIdentifiersFromHitTestResults:hitTestResults];
  NSArray<DEPatchInstance *> *patchModels = [_currentContainer findPatchesWithIdentifiers:hitTestLayers];
  return patchModels.lastObject;
}

- (BOOL)_layerCanBecomeSelectionParent:(DEPatchInstance *)model
{
  DELayer *modelHierarchy = [_currentContainer.layerHierarchy find:model.identifier];
  return modelHierarchy.sublayers.count > 0;
}

- (BOOL)_shouldPromoteSelectionToSelectionParent:(DEPatchInstance *)model
{
  if (!_shiftDown && [_currentSelection containsObject:@(model.identifier)]) {
    if ([self _layerCanBecomeSelectionParent:model]) {
      return YES;
    }
  }
  return NO;
}

- (BOOL)_isLayerValidForHitTesting:(DEPatchInstance *)model hitTestLayers:(NSArray<NSNumber *> *)hitTestLayers
{
  // If we are not holding shift during selection and we click a layer inside a layer that is already selected
  // then we can override the selection with that layer inside the selected parent
  BOOL shouldFocusDownIntoLayer = !_shiftDown;

  // If we have a current selection parent and it's not the only thing we've hit tested and it's the shallowest object then we
  // want to skip and hit test the next shallowest object
  BOOL shouldSkipHitTestingSelectionParent =
    hitTestLayers.count > 0 && [hitTestLayers.lastObject isEqualToNumber:@(_currentSelectionParent)];

  BOOL valid = YES;
  // If this model is the current focus and we have a deeper hit test result then skip this as a hit candidate
  if (shouldSkipHitTestingSelectionParent && model.identifier == _currentSelectionParent) {
    valid = NO;
  }
  if (shouldFocusDownIntoLayer && [_currentSelection containsObject:@(model.identifier)]) {
    // If we can focus into this layer then skip it from being selected as a hit candidate
    if ([self _layerCanBecomeSelectionParent:model]) {
      valid = NO;
    }
  }
  return valid;
}

- (BOOL)hitTestResults:(NSArray<DEPatchIndexPathModel *> *)hitResults
  includeAnyLayerInSelection:(NSArray<NSNumber *> *)selection
{
  return [hitResults de_firstObjectPassingTest:^BOOL(DEPatchIndexPathModel *obj, NSUInteger idx, BOOL *stop) {
           return [selection containsObject:@(obj.legacyPatchID)];
         }] != nil;
}

- (void)setActiveState:(DEIdentifier)activeState
{
  DSetterReturnIfSameValue(_activeState, activeState);

  _activeState = activeState;

  if (_activeState == _selectionState) {
    _shouldSelectContainer = NO;
  }
}

@end
