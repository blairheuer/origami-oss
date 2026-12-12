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

#import "DEVisualLayoutReorderOperation.h"

#import <DEReportObjC/DEReportObjC.h>
#import <EditorLib/DEEditorSurfaceViewController.h>
#import <Model/DECommonPatches.h>
#import <Model/DECommonPorts.h>
#import <Model/DELayer+Mutations.h>
#import <Model/DELayerHierarchy.h>
#import <Model/DELibraryInstance.h>
#import <Model/DEPatchAndValuesModel+Mutations.h>
#import <Model/DEPatchGraph.h>
#import <Model/DEPatchModel+Mutations.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEPortModel.h>
#import <Model/DEValue.h>
#import <Model/NSNumber+DEIdentifier.h>
#import <Renderer/DREditingLayerInfo.h>
#import <Utils/NSArray+DAdditions.h>
#import <Utils/NSDictionary+DAdditions.h>
#import <Utils/NSEvent+DAdditions.h>
#import <diamond/foundation/render_layer.h>

#import "DECanvasLayerModel.h"
#import "DECanvasProperty.h"
#import "DEInsertionModel+Mutations.h"
#import "DELayer+VisualLayout.h"
#import "DELayout.h"
#import "DEVisualLayout.h"
#import "DEVisualLayoutAnalytics.h"
#import "DEVisualLayoutValuesToEngine.h"

@implementation DEVisualLayoutReorderOperation {
  __weak id<DEVisualLayoutInterface> _delegate;
  NSArray<DEPatchInstance *> *_selectedPatches;
  NSArray<DECanvasLayerModel *> *_selectedCanvasLayers;
  NSArray<DEPatchInstance *> *_placeholders;
  NSArray<NSNumber *> *_placeholderIdxToSelectedCanvasLayerIdx;
  DEInsertionModel *_initialInsertionModel;

  NSDictionary<NSNumber *, DEValue *> *_initialValues;
  NSArray<DEVisualLayoutScenario *> *_visualLayoutCases;
  NSArray<DEVisualLayoutScenario *> *_visualLayoutCasesWithoutDirection;

  DEVisualLayoutScenario *_currentScenario;

  DELayer *_parentOfSelectedLayers;
  DECanvasLayerModel *_parentLayer;
  // Just track the apply on visual layout analytics once.
  BOOL _valueAnalyticsAlreadySent;

  BOOL _hasInitHappened;
  NSMutableSet<NSNumber *> *_ignorePorts;
}

- (instancetype)initWithWithDelegate:(id<DEVisualLayoutInterface>)delegate
                       fromSelection:(NSArray<NSNumber *> *)selection
{
  self = [super init];
  if (!self) {
    return nil;
  }
  _delegate = delegate;
  _hasInitHappened = NO;
  [self _setSelection:selection];
  return self;
}

+ (instancetype)operationWithDelegate:(id<DEVisualLayoutInterface>)delegate
                        fromSelection:(NSArray<NSNumber *> *)selection
{
  return [[DEVisualLayoutReorderOperation alloc] initWithWithDelegate:delegate fromSelection:selection];
}

- (void)_setSelection:(NSArray<NSNumber *> *)selection
{
  DEPatchContainer *currentContainer = _delegate.currentContainer;

  _parentOfSelectedLayers =
    [currentContainer.layerHierarchy findParentOfLayerWithIdentifier:selection.firstObject.deIdentifierValue];
  DEReportMustFixIfTrue(!_parentOfSelectedLayers || _parentOfSelectedLayers.isTopLevelHierarchy,
                        @"Couldn't find a parent layer with id:%llu",
                        selection.firstObject.deIdentifierValue);

  _parentLayer = [_delegate canvasLayerModelForIdentifier:_parentOfSelectedLayers.identifier];

  NSMutableDictionary<NSNumber *, NSNumber *> *mapLayerIdToIndex = [NSMutableDictionary dictionary];
  [_parentOfSelectedLayers.sublayers enumerateObjectsUsingBlock:^(DELayer *obj, NSUInteger idx, BOOL *stop) {
    mapLayerIdToIndex[@(obj.identifier)] = @(idx);
  }];

  // The selection is not ordered, But we need to rely on the LayerHierarchy order.
  NSArray<NSNumber *> *sortedSelectionFromHierarchy =
    [selection sortedArrayUsingComparator:^NSComparisonResult(NSNumber *obj1, NSNumber *obj2) {
      return (mapLayerIdToIndex[obj1].integerValue < mapLayerIdToIndex[obj2].integerValue) ? NSOrderedAscending
                                                                                           : NSOrderedDescending;
    }];

  _selectedPatches = [sortedSelectionFromHierarchy map:^id(NSNumber *obj) {
    return [currentContainer.patchGraph findPatchWithIdentifier:obj.deIdentifierValue];
  }];

  _selectedCanvasLayers = [_selectedPatches map:^id(DEPatchInstance *obj) {
    return [self->_delegate canvasLayerModelForIdentifier:obj.identifier];
  }];
}

/**
 * Store the current state
 * Get the current real positions and size of selected layers
 * Start ignoring intermediate updates:
   - Ignore changes on position and position type on selected layers
   - Ignore focus and patch updates on layer list and inspector surfaces
 * Create an insertion model with:
  - New Placeholders contigous with the size of the selected layers
  - Selected Layers Have this temporary changes:
    + Are now absolute position with the real positions set
    + Are moved to the top of the layer hierarchy moment
  - Focus is the same selected layers.
 * Insert insertion model
 */
- (DEInsertionModel *)_insertionModelForInitializingPlaceholdersAndConfigureSelectedLayers
{
  NSMutableDictionary<NSNumber *, DEValue *> *initialValues = [NSMutableDictionary dictionary];
  NSMutableArray<DEPatchInstance *> *placeholders = [NSMutableArray array];
  NSMutableArray<NSNumber *> *placeholderIdxToSelectedCanvasLayerIdx = [NSMutableArray new];
  _ignorePorts = [NSMutableSet set];

  _initialInsertionModel = [_delegate.currentContainerInsertionModel copy];

  [self _trackSetValueAnalytics];

  DEInsertionModel *mutation = _delegate.currentContainerInsertionModel;
  mutation = [mutation insertionModelWithUndoBehavior:DEUndoBehaviorCoalesceWithNextAction];

  for (NSUInteger i = 0; i < _selectedCanvasLayers.count; i++) {
    DECanvasLayerModel *selectedLayer = _selectedCanvasLayers[i];

    // NOTE: There used to be an override here for components that do not expose a position
    // type port, but that does not work with normalization because we cannot reference
    // the internal layer with the proper identifiers with how canvas is currently implemented.
    // Instead we just skip these layers for now.
    DECanvasLayerModel *layerToDrag = selectedLayer;
    if (!selectedLayer.positionTypeProperty) {
      continue;
    }

    DEValue *positionTypeValue = [_delegate valueFromProperty:layerToDrag.positionTypeProperty];
    const BOOL isAbsolute = (static_cast<diamond::engine::PositionType>(positionTypeValue.integerValue) ==
                             diamond::engine::PositionType::ABSOLUTE);
    // Skip layers that have absolute positioning since they can be moved freely without reordering the layer list.
    if (isAbsolute) {
      continue;
    }

    initialValues[@(layerToDrag.positionTypeProperty.layerPort.identifier)] = positionTypeValue;

    if (layerToDrag.positionProperty) {
      // We will be updating the position while doing visual layout, so make sure we revert it
      // back to whatever it started as, even though this must be relatively positioned, so the
      // value doesn't really matter.
      DEValue *positionValue = [_delegate valueFromProperty:layerToDrag.positionProperty];
      initialValues[@(layerToDrag.positionProperty.layerPort.identifier)] = positionValue;
    }

    auto parentLayer = [mutation.patch.layerHierarchy find:_parentOfSelectedLayers.identifier];

    if (selectedLayer.sizeProperty) {
      DEValue *sizeValue = [_delegate valueFromProperty:selectedLayer.sizeProperty];
      initialValues[@(selectedLayer.sizeProperty.layerPort.identifier)] = sizeValue;
    }

    if (selectedLayer.anchorProperty) {
      initialValues[@(selectedLayer.anchorProperty.layerPort.identifier)] =
        [_delegate valueFromProperty:selectedLayer.anchorProperty];
    }

    initialValues[@(selectedLayer.positionProperty.layerPort.identifier)] =
      [_delegate valueFromProperty:selectedLayer.positionProperty];

    DREditingLayerInfo *layerRenderInfo = [_delegate layerInfoForEditingForLayerPatch:selectedLayer.identifier
                                                                            loopIndex:0];

    DELibraryInstance placeholderInstance = [_delegate libraryPatchWithPrototype:DEPatchPrototypePlaceholderLayer];
    DECanvasLayerModel *placeholderCanvasModel = [DECanvasLayerModel modelWithLayerPatch:placeholderInstance.instance
                                                                           bindingsState:nil];

    DEValue *positionValue =
      [DEValue valueWithFloatVec2:DEFloatVec2 {layerRenderInfo.position.x, layerRenderInfo.position.y}];
    DEValue *topLeftAnchorValue =
      [DEValue valueWithFloatVec2:DEFloatVec2 {0, 0}]; // Always use top-left anchor when reordering layers.

    NSDictionary<NSNumber *, DEValue *> *values = @{
      @(placeholderCanvasModel.sizeProperty.layerPort.identifier) : [DEValue
        valueWithDimensionVec2:diamond::engine::DimensionVec2Make({layerRenderInfo.boundingRectInRoot.size.width,
                                                                   layerRenderInfo.boundingRectInRoot.size.height})],
      @(placeholderCanvasModel.layoutMarginProperty.layerPort.identifier) : selectedLayer.layoutMarginProperty
        ? [_delegate valueFromProperty:selectedLayer.layoutMarginProperty]
        : [DEValue valueWithFloatVec4:{
                                        0,
                                        0,
                                        0,
                                        0,
    }],
      @(layerToDrag.positionTypeProperty.layerPort.identifier) :
        [DEValue valueWithInteger:static_cast<diamond::engine::Integer>(diamond::engine::PositionType::ABSOLUTE)],
      @(layerToDrag.positionProperty.layerPort.identifier) : positionValue,
      @(layerToDrag.sizeProperty.layerPort.identifier) :
        [DEValue valueWithFloatVec2:DEFloatVec2 {layerRenderInfo.boundingRectInRoot.size.width,
                                                 layerRenderInfo.boundingRectInRoot.size.height}],
      @(layerToDrag.anchorProperty.layerPort.identifier) : topLeftAnchorValue,
    };

    if (selectedLayer != layerToDrag) {
      values = [values dictionaryByAddingDictionary:@{
        @(selectedLayer.positionProperty.layerPort.identifier) : positionValue,
        @(selectedLayer.anchorProperty.layerPort.identifier) : topLeftAnchorValue,
      }];
    }

    [_ignorePorts addObject:@(selectedLayer.positionTypeProperty.layerPort.identifier)];
    [_ignorePorts addObject:@(selectedLayer.positionProperty.layerPort.identifier)];
    [_ignorePorts addObject:@(selectedLayer.sizeProperty.layerPort.identifier)];

    [placeholders addObject:placeholderInstance.instance];
    [placeholderIdxToSelectedCanvasLayerIdx addObject:@(i)];
    mutation = [mutation insertionModelWithFocus:nil];
    mutation = [mutation insertLayerInstanceFromLibrary:placeholderInstance
                                              asChildOf:parentLayer
                                             mainLookup:_delegate.mainLookup];
    mutation = [mutation addValues:values];
  }

  _placeholders = [placeholders copy];
  _placeholderIdxToSelectedCanvasLayerIdx = [placeholderIdxToSelectedCanvasLayerIdx copy];
  initialValues[@(_parentLayer.layoutDirectionProperty.layerPort.identifier)] =
    [_delegate valueFromProperty:_parentLayer.layoutDirectionProperty];
  initialValues[@(_parentLayer.layoutAlignmentProperty.layerPort.identifier)] =
    [_delegate valueFromProperty:_parentLayer.layoutAlignmentProperty];
  _initialValues = initialValues;

  for (DECanvasLayerModel *p in _selectedCanvasLayers) {
    auto parentLayer = [mutation.patch.layerHierarchy find:_parentOfSelectedLayers.identifier];

    auto updatedLayerHierarchy = [mutation.patch.layerHierarchy
      layerHierarchyByReplacingLayerWithId:parentLayer.identifier
                                 withLayer:[parentLayer modelByMovingSublayer:p.identifier
                                                                      toIndex:parentLayer.sublayers.count - 1]];

    mutation = [mutation insertionModelWithPatch:[mutation.patch modelByUpdatingLayerHierarchy:updatedLayerHierarchy]];
    mutation = [mutation insertionModelWithFocus:_delegate.focus];
  }

  return mutation;
}

- (nullable NSArray<DEVisualLayoutScenario *> *)_computeSpeculativeLayoutCases
{
  if (_parentOfSelectedLayers) {
    auto parentId = _parentOfSelectedLayers.identifier;
    auto interestingLayers = std::unordered_set<DEIdentifier>();
    interestingLayers.emplace(parentId);
    for (DECanvasLayerModel *selectedLayer in _selectedCanvasLayers) {
      interestingLayers.emplace(selectedLayer.identifier);
    }

    DEVisualLayoutContainer *root = [_parentOfSelectedLayers
      convertHierarchyToVisualLayout:_delegate
                   interestingLayers:interestingLayers
               convertToAbsoluteSize:^BOOL(DESize size, __kindof DEVisualLayoutLayer *_Nonnull container) {
                 // For the root we need the absolute value in case if the size is based on parent size
                 return DESizeIsBasedOnParent(size) && container.identifier == parentId;
               }];

    NSArray<__kindof DEVisualLayoutLayer *> *selectedVisualLayoutLayers =
      [[[_selectedCanvasLayers map:^id(DECanvasLayerModel *obj) {
        return [root findLayerWithID:obj.identifier];
      }] reverseObjectEnumerator] allObjects];
    return [DEVisualLayout possibleTargetsForReorderingLayers:selectedVisualLayoutLayers inHierarchy:root];
  }
  return nil;
}

- (void)_startIgnoringIntermediateUpdates:(NSSet<NSNumber *> *)ports
{
  // During layout reordering do not update intermediate changes to the following surfaces.
  // just update the final state on either commit or cancel.
  // TODO: Remove in favor of ModelController transactions
  [_delegate stopUpdatesForSurfaces:[NSSet setWithObjects:@(DEEditorSurfaceTypeLayerList),
                                                          @(DEEditorSurfaceTypeInspector),
                                                          @(DEEditorSurfaceTypeVariablesInspector),
                                                          nil]
                      portsToIgnore:ports];
}

- (void)startLayoutReordering
{
  _visualLayoutCases = [self _computeSpeculativeLayoutCases];
  if (self.hasCases) {
    DEVisualLayoutContainer *originalRoot = _visualLayoutCases.firstObject.inputHierarchy;
    DEVisualLayoutContainer *parentContainer = [originalRoot findLayerWithID:_parentLayer.identifier];
    _visualLayoutCasesWithoutDirection =
      [_visualLayoutCases objectsPassingTest:^BOOL(DEVisualLayoutScenario *obj, NSUInteger idx, BOOL *stop) {
        return (parentContainer.direction == obj.direction);
      }];
  }
}

- (void)commitLayoutReordering
{
  if (self.hasCases) {
    DEPatchContainer *currentContainer = _initialInsertionModel.patch;
    DELayer *parentLayerHierarchy = [currentContainer.layerHierarchy find:_parentLayer.identifier];

    // Index the original layer hierarchies by id
    NSMutableDictionary<NSNumber *, DELayer *> *sublayersById =
      [[parentLayerHierarchy.sublayers indexBy:^id<NSCopying>(DELayer *obj) {
        return @(obj.identifier);
      }] mutableCopy];

    // Create a new sublayers array with the existing layers hierarchies, but in the order specified by the
    // Visual Layout scenario. This is done because more than one layer might've move (like absolute layers)
    NSMutableArray<DELayer *> *newSublayers =
      [[_currentScenario.hierarchy.children map:^DELayer *(__kindof DEVisualLayoutLayer *obj) {
        return sublayersById[@(obj.identifier)];
      }] mutableCopy];

    DELayer *updatedLayerHierarchy =
      [parentLayerHierarchy modelWithSublayers:[[newSublayers reverseObjectEnumerator] allObjects]];

    DELayerHierarchy *updatedRootLayerHierarchy =
      [currentContainer.layerHierarchy layerHierarchyByReplacingLayerWithId:parentLayerHierarchy.identifier
                                                                  withLayer:updatedLayerHierarchy];
    DEPatchContainer *patch = [currentContainer modelByUpdatingLayerHierarchy:updatedRootLayerHierarchy];

    NSArray<NSNumber *> *placeholdersIds = [_placeholders map:^id(DEPatchInstance *obj) {
      return @(obj.identifier);
    }];

    patch = [patch modelByDeletingPatchesWithIdentifiers:placeholdersIds];

    NSDictionary<NSNumber *, DEValue *> *values =
      [_initialValues dictionaryByAddingDictionary:[self portValuesForScenario:_currentScenario]];
    DEInsertionModel *im = [DEInsertionModel modelWithPatch:patch values:values];

    [_delegate resumeUpdatesToSurfaces];
    [self->_delegate insertInsertionModel:im priorityRenderer:_delegate.activeRenderer];
    [DEVisualLayoutAnalytics trackCommit:DEVisualLayoutAnalyticsOperationReorder
                         numberOfPatches:_selectedPatches.count];
  }
}

- (void)cancelLayoutReordering
{
  [_delegate resumeUpdatesToSurfaces];

  // revert to the initial state
  DEInsertionModel *mutation = [_initialInsertionModel addValues:_initialValues];
  [self->_delegate insertInsertionModel:mutation priorityRenderer:self->_delegate.activeRenderer];

  [DEVisualLayoutAnalytics trackCancel:DEVisualLayoutAnalyticsOperationReorder];
}

- (nullable DEVisualLayoutScenario *)_selectVisualLayoutCaseBasedOnMousePosition:(CGPoint)mousePosition
{
  if (_parentLayer && _selectedPatches && _selectedPatches.count > 0) {
    const bool shiftDown = NSApp.currentEvent.shiftIsDown;
    NSArray<DEVisualLayoutScenario *> *const finalCases =
      shiftDown ? _visualLayoutCases : _visualLayoutCasesWithoutDirection;

    const CGPoint centroidInRoot = [self _centroidOfSelectedLayers];
    const CGPoint centroidInParent = [_delegate convertPointInRenderer:centroidInRoot toLayerPatch:_parentLayer];
    return [DEVisualLayout selectScenarioForReorderingLayers:finalCases
                                      basedOnPointerPosition:DEPositionMake(centroidInParent.x, centroidInParent.y)];
  }
  return nil;
}

- (BOOL)updateMousePosition:(CGPoint)p
{
  BOOL changedScenario = NO;
  if (self.hasCases) {
    auto selectedCase = [self _selectVisualLayoutCaseBasedOnMousePosition:p];
    if (selectedCase != _currentScenario) {
      _currentScenario = selectedCase;
      [self _applyVisualLayout:selectedCase];
      changedScenario = YES;
    }
  }
  return changedScenario;
}

- (BOOL)hasCases
{
  return _visualLayoutCases.count > 0;
}

- (void)_applyVisualLayout:(DEVisualLayoutScenario *)aCase
{
  DEInsertionModel *im = nil;
  DEPatchContainer *currentContainer = nil;
  if (!_hasInitHappened) {
    if (self.hasCases) {
      im = [self _insertionModelForInitializingPlaceholdersAndConfigureSelectedLayers];
      currentContainer = im.patch;
      [self _startIgnoringIntermediateUpdates:_ignorePorts];
      _hasInitHappened = YES;
    }
  } else {
    im = _delegate.currentContainerInsertionModel;
    currentContainer = _delegate.currentContainer;
  }

  DELayer *parentLayerHierarchy = [currentContainer.layerHierarchy find:_parentLayer.identifier];

  // We index the original sublayers by id
  NSMutableDictionary<NSNumber *, DELayer *> *sublayersById =
    [[parentLayerHierarchy.sublayers indexBy:^id<NSCopying>(DELayer *obj) {
      return @(obj.identifier);
    }] mutableCopy];

  NSMutableArray<DELayer *> *layerHierarchiesOfLayersBeingDragged = [NSMutableArray new];

  // Because the placeholders are in place of the original layers
  // we replace the pointers to the layers being moved to their respective placeholders
  // We keep track separately the layer hierarchies of the actual layers
  for (NSUInteger placeholderIdx = 0; placeholderIdx < _placeholders.count; placeholderIdx++) {
    // Not all selected layers will have a placeholder, so we cannot use the
    // placeholderIdx to find the corresponding layer directly. Instead, we
    // use a map of indices that was generated when generating the placeholders.
    NSNumber *selectedCanvasLayerIdxNumber = placeholderIdx < _placeholderIdxToSelectedCanvasLayerIdx.count
      ? _placeholderIdxToSelectedCanvasLayerIdx[placeholderIdx]
      : nil;
    if (selectedCanvasLayerIdxNumber == nil) {
      DEReportMustFix(@"Unable to find corresponding layer for placeholder: none specified.");
      continue;
    }

    NSUInteger selectedCanvasLayerIdx = [selectedCanvasLayerIdxNumber unsignedIntegerValue];
    if (selectedCanvasLayerIdx >= _selectedCanvasLayers.count) {
      DEReportMustFix(@"Unable to find corresponding layer for placeholder: invalid index.");
      continue;
    }

    const DEIdentifier originalLayerID = _selectedCanvasLayers[selectedCanvasLayerIdx].identifier;
    if (!originalLayerID) {
      DEReportMustFix(@"Unable to find corresponding layer for placeholder: invalid identifier.");
      continue;
    }

    DELayer *originalLayer = sublayersById[@(originalLayerID)];
    if (!originalLayer) {
      DEReportMustFix(@"Unable to find corresponding layer for placeholder: not found in map.");
      continue;
    }

    DELayer *placeholderLayer = sublayersById[@(_placeholders[placeholderIdx].identifier)];
    if (!placeholderLayer) {
      DEReportMustFix(@"Unable to find placeholder layer: not found in map.");
      continue;
    }

    // If we got here, then we are good, put the original layer in a side
    // storage and replace it in the main map with the placeholer layer.
    layerHierarchiesOfLayersBeingDragged[placeholderIdx] = originalLayer;
    sublayersById[@(originalLayerID)] = placeholderLayer;
  }

  // Now, the scenario has an array of the original layers in a specific order, so we use that ordering
  // Except that, when we want to place one of the layers being dragged, we place its respective placeholder
  // because the index was updated above
  NSMutableArray<DELayer *> *newSublayers =
    [[aCase.hierarchy.children map:^DELayer *(__kindof DEVisualLayoutLayer *obj) {
      return sublayersById[@(obj.identifier)];
    }] mutableCopy];

  // At this point we have an array with the placeholders and the layers not being dragged
  // we insert the layers being dragged at the beginning so they don't get occluded by anything while dragging
  [newSublayers
    insertObjects:layerHierarchiesOfLayersBeingDragged
        atIndexes:[NSIndexSet indexSetWithIndexesInRange:NSMakeRange(0, layerHierarchiesOfLayersBeingDragged.count)]];

  DELayer *updatedLayerHierarchy =
    [parentLayerHierarchy modelWithSublayers:[[newSublayers reverseObjectEnumerator] allObjects]];

  auto updatedRootLayerHierarchy =
    [currentContainer.layerHierarchy layerHierarchyByReplacingLayerWithId:parentLayerHierarchy.identifier
                                                                withLayer:updatedLayerHierarchy];
  auto patch = [currentContainer modelByUpdatingLayerHierarchy:updatedRootLayerHierarchy];

  NSDictionary<NSNumber *, DEValue *> *portV =
    [im.values dictionaryByAddingDictionary:[self portValuesForScenario:aCase]];

  im = [[im insertionModelWithPatch:patch] insertionModelWithValues:portV];
  im = [im insertionModelWithUndoBehavior:DEUndoBehaviorCoalesceWithNextAction];

  [self->_delegate insertInsertionModel:im priorityRenderer:self->_delegate.activeRenderer];
}

- (NSDictionary<NSNumber *, DEValue *> *)portValuesForScenario:(DEVisualLayoutScenario *)scenario
{
  DEFloatVec2 alignment = diamond::layout::convertContainerAlignmentToVec2(_currentScenario.alignment);
  diamond::engine::FlexDirection direction =
    diamond::layout::convertContainerDirectionToFlexDirection(_currentScenario.direction);
  DEValue *alignmentValue = [DEValue valueWithFloatVec2:alignment];
  DEValue *directionValue = [DEValue valueWithInteger:static_cast<DEInteger>(direction)];

  return @{
    @(_parentLayer.layoutDirectionProperty.layerPort.identifier) : directionValue,
    @(_parentLayer.layoutAlignmentProperty.layerPort.identifier) : alignmentValue,
  };
}

- (void)_trackSetValueAnalytics
{
  // Only send the value analytics for a particular prospective layout once. Since this happens a lot it could be very noisy
  // And just tracking one case is enough to understand the most common usage on this feature.
  if (!_valueAnalyticsAlreadySent) {
    _valueAnalyticsAlreadySent = YES;
    if (_parentOfSelectedLayers.sublayers.count == _selectedPatches.count) {
      [DEVisualLayoutAnalytics trackSetValue:DEVisualLayoutAnalyticsOperationReorder
                                  onPortName:_parentLayer.layoutAlignmentProperty.layerPort.name
                             numberOfPatches:_selectedPatches.count];
    } else {
      [DEVisualLayoutAnalytics trackReorder:DEVisualLayoutAnalyticsOperationReorder
                            numberOfPatches:_selectedPatches.count];
    }
  }
}

- (CGPoint)_centroidOfSelectedLayers
{
  CGPoint result = CGPointZero;
  if (!_selectedPatches || _selectedPatches.count == 0) {
    return result;
  }

  for (DEPatchInstance *const patch in _selectedPatches) {
    const CGRect boundingRect =
      [_delegate layerInfoForEditingForLayerPatch:patch.identifier loopIndex:0].boundingRectInRoot;

    const CGPoint layerCenter = CGPointMake(CGRectGetMidX(boundingRect), CGRectGetMidY(boundingRect));
    result.x += layerCenter.x;
    result.y += layerCenter.y;
  }
  result.x /= _selectedPatches.count;
  result.y /= _selectedPatches.count;
  return result;
}

@end
