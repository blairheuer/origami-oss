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

#import "DECanvasProspectiveLayoutManager.h"

#import <DEReportObjC/DEReportObjC.h>
#import <EditorLib/DEEditorSurfaceViewController.h>
#import <Model/DECommonPatches.h>
#import <Model/DECommonPorts.h>
#import <Model/DEIdentifier.h>
#import <Model/DELayer+Mutations.h>
#import <Model/DELayerHierarchy.h>
#import <Model/DEPatchAndValuesModel+Mutations.h>
#import <Model/DEPatchGraph.h>
#import <Model/DEPatchModel+Classifications.h>
#import <Model/DEPatchModel+Mutations.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEPortModel.h>
#import <Model/DEValue.h>
#import <Model/NSNumber+DEIdentifier.h>
#import <Renderer/DREditingLayerInfo.h>
#import <diamond/foundation/render_layer.h>

#import "DECanvasDrawingToolbarItem.h"
#import "DECanvasLayerModel.h"
#import "DECanvasProperty.h"
#import "DEInsertionModel+Mutations.h"
#import "DELayer+VisualLayout.h"
#import "DELayout.h"
#import "DEVisualLayout.h"
#import "DEVisualLayoutAnalytics.h"
#import "DEVisualLayoutValuesToEngine.h"

@implementation DECanvasProspectiveLayoutManager {
  __weak id<DEVisualLayoutInterface> _delegate;

  DELibraryInstance _layoutPlaceholderInstance;
  CGSize _placeholderSize;

  DECanvasLayerModel *_currentSelectedLayer;
  DECanvasLayerModel *_parentOfSelectedLayer;
  DEPatchInstance *_selectedPatch;
  DEPatchInstance *_parentOfSelectedPatch;

  NSArray<DEVisualLayoutScenario *> *_visualLayoutCases;
  DEVisualLayoutScenario *_previousScenario;

  NSDictionary<NSNumber *, DEValue *> *_initialState;
  // Just track the setValue on visual layout analytics only once.
  BOOL _valueAnalyticsAlreadySent;
}

- (instancetype)initWithWithDelegate:(id<DEVisualLayoutInterface>)delegate
                       fromSelection:(NSArray<NSNumber *> *)selection
                 withPlaceholderSize:(CGSize)placeholderSize
{
  self = [super init];
  if (!self) {
    return nil;
  }
  _delegate = delegate;
  _placeholderSize = placeholderSize;
  [self _setSelection:selection];
  return self;
}

+ (instancetype)managerWithDelegate:(id<DEVisualLayoutInterface>)delegate
                      fromSelection:(NSArray<NSNumber *> *)selection
                withPlaceholderSize:(CGSize)placeholderSize
{
  return [[DECanvasProspectiveLayoutManager alloc] initWithWithDelegate:delegate
                                                          fromSelection:selection
                                                    withPlaceholderSize:placeholderSize];
}

- (void)_setSelection:(NSArray<NSNumber *> *)selection
{
  if (selection.count == 1) {
    DEPatchContainer *currentContainer = _delegate.currentContainer;
    _selectedPatch = [currentContainer.patchGraph findPatchWithIdentifier:selection.firstObject.deIdentifierValue];
    DEReportMustFixIfNil(_selectedPatch, @"Patch with id:%llu not found", selection.firstObject.deIdentifierValue);

    DELayer *parentLayerHierarchy =
      [currentContainer.layerHierarchy findParentOfLayerWithIdentifier:_selectedPatch.identifier];
    if (parentLayerHierarchy && !parentLayerHierarchy.isTopLevelHierarchy) {
      _parentOfSelectedPatch = [currentContainer.patchGraph findPatchWithIdentifier:parentLayerHierarchy.identifier];
      DEReportMustFixIfNil(_parentOfSelectedPatch, @"Patch with id:%llu not found", parentLayerHierarchy.identifier);
      _parentOfSelectedLayer = [_delegate canvasLayerModelForIdentifier:_parentOfSelectedPatch.identifier];
    } else {
      // If the selected layer is and artboard, then we don't have a parent.
      _parentOfSelectedLayer = nil;
      _parentOfSelectedPatch = nil;
    }

    _currentSelectedLayer = [_delegate canvasLayerModelForIdentifier:_selectedPatch.identifier];
  }
}

- (DELayer *)_hierarchyModelFromLayer:(DECanvasLayerModel *)layer
{
  DEPatchContainer *currentContainer = _delegate.currentContainer;
  return [currentContainer.layerHierarchy find:layer.identifier];
}

- (void)startProspectiveLayout
{
  [self _recordInitialState];
  _visualLayoutCases = [self _computeSpeculativeLayoutCases];
  if (_visualLayoutCases.count) {
    [self _startIgnoringIntermediateUpdates];
  }
}

- (void)_startIgnoringIntermediateUpdates
{
  // During layout reordering do not update intermediate changes to the following surfaces.
  // just update the final state on either commit or cancel.
  NSMutableSet<NSNumber *> *ignorePorts = [NSMutableSet set];
  [ignorePorts addObject:@(_currentSelectedLayer.positionTypeProperty.layerPort.identifier)];
  [ignorePorts addObject:@(_currentSelectedLayer.positionProperty.layerPort.identifier)];

  // TODO: Remove in favor of ModelController transactions
  [_delegate stopUpdatesForSurfaces:[NSSet setWithObjects:@(DEEditorSurfaceTypeLayerList),
                                                          @(DEEditorSurfaceTypeInspector),
                                                          @(DEEditorSurfaceTypeVariablesInspector),
                                                          nil]
                      portsToIgnore:ignorePorts];
}

- (void)_invalidateCases
{
  _visualLayoutCases = nil;
  _previousScenario = nil;
}

- (void)endProspectiveLayout
{
  [self _removePlaceholder];
  [self _invalidateCases];
  [_delegate resumeUpdatesToSurfaces];
  [DEVisualLayoutAnalytics trackCommit:DEVisualLayoutAnalyticsOperationAdd numberOfPatches:1];
}

- (void)cancelPropspectiveLayout
{
  [self _revertToInitalState];
  [self _invalidateCases];
  [_delegate resumeUpdatesToSurfaces];
  [self _removePlaceholder];
  [DEVisualLayoutAnalytics trackCancel:DEVisualLayoutAnalyticsOperationAdd];
}

- (BOOL)updateMousePosition:(CGPoint)p
{
  BOOL changedScenario = NO;
  if (_visualLayoutCases) {
    auto selectedCase = [self _selectVisualLayoutCaseBasedOnMousePosition:p];
    if (selectedCase != _currentScenario) {
      _previousScenario = _currentScenario;
      changedScenario = YES;
      _currentScenario = selectedCase;
      [self _applyVisualLayout:selectedCase];
    }
  }
  return changedScenario;
}

- (void)_createAndInsertPlaceholderInto:(DELayer *)parent
{
  _layoutPlaceholderInstance = [_delegate libraryPatchWithPrototype:DEPatchPrototypePlaceholderLayer];
  DECanvasLayerModel *placeholderCanvasModel =
    [DECanvasLayerModel modelWithLayerPatch:_layoutPlaceholderInstance.instance bindingsState:nil];
  NSDictionary<NSNumber *, DEValue *> *values = @{
    @(placeholderCanvasModel.sizeProperty.layerPort.identifier) : [DEValue
      valueWithDimensionVec2:diamond::engine::DimensionVec2Make({_placeholderSize.width, _placeholderSize.height})]
  };

  _layoutPlaceholderInstance.values = [_layoutPlaceholderInstance.values dictionaryByAddingDictionary:values];

  DEInsertionModel *mutation;

  mutation = [_delegate.currentContainerInsertionModel insertLayerInstanceFromLibrary:_layoutPlaceholderInstance
                                                                            asChildOf:parent
                                                                           mainLookup:_delegate.mainLookup];
  mutation = [mutation insertionModelWithFocus:_delegate.focus];
  mutation = [mutation insertionModelWithUndoBehavior:DEUndoBehaviorCoalesceWithNextAction];

  [self->_delegate insertInsertionModel:mutation priorityRenderer:self->_delegate.activeRenderer];
}

- (void)_removePlaceholder
{
  if (!_layoutPlaceholderInstance.instance) {
    return;
  }

  DEPatchContainer *newCurrent = [_delegate.currentContainer
    modelByDeletingPatchesWithIdentifiers:@[ @(_layoutPlaceholderInstance.instance.identifier) ]];
  DEInsertionModel *insertionModel = [[[_delegate.currentContainerInsertionModel insertionModelWithPatch:newCurrent]
    insertionModelWithFocus:_delegate.focus] insertionModelWithUndoBehavior:DEUndoBehaviorCoalesceWithNextAction];

  // Here we don't use a priority renderer because we expect that another insertion model will
  // quickly follow. We don't want the renderer to start until that other insertion model arrives
  [self->_delegate insertInsertionModel:insertionModel priorityRenderer:nil];
}

- (DELibraryInstance)layoutPlaceholderInstance
{
  return _layoutPlaceholderInstance;
}

- (nullable DECanvasLayerModel *)rootLayerForVisualLayout
{
  if (_parentOfSelectedPatch && _parentOfSelectedLayer &&
      [_parentOfSelectedPatch canContainChildLayers:_delegate.mainLookup] &&
      _parentOfSelectedLayer.layoutEnabledProperty) {
    return _parentOfSelectedLayer;
  } else if ([_selectedPatch canContainChildLayers:_delegate.mainLookup] &&
             _currentSelectedLayer.layoutEnabledProperty) {
    return _currentSelectedLayer;
  }
  return nil;
}

- (nullable NSArray<DEVisualLayoutScenario *> *)_computeSpeculativeLayoutCases
{
  DECanvasLayerModel *visualLayoutRoot = [self rootLayerForVisualLayout];
  if (visualLayoutRoot) {
    auto interestingLayers = std::unordered_set<DEIdentifier>();
    interestingLayers.emplace(visualLayoutRoot.identifier);
    interestingLayers.emplace(_selectedPatch.identifier);

    DEVisualLayoutContainer *root = [[self _hierarchyModelFromLayer:visualLayoutRoot]
      convertHierarchyToVisualLayout:_delegate
                   interestingLayers:interestingLayers
               convertToAbsoluteSize:^BOOL(DESize size, __kindof DEVisualLayoutLayer *_Nonnull container) {
                 // For the root we need the absolute value in case the size is based on parent
                 return (DESizeIsBasedOnParent(size) && container.identifier == visualLayoutRoot.identifier);
               }];

    DEVisualLayoutLayer *selectVisualLayoutLayer = [root findLayerWithID:_selectedPatch.identifier];

    // This could be because the selected layer is a mask or some other reason, but in any case there shouldn't be any
    // layout scenarios to compute.
    if (nil == selectVisualLayoutLayer) {
      return nil;
    }

    DEVisualLayoutLayer *adding =
      [[DEVisualLayoutLayer alloc] initWithIdentifier:_layoutPlaceholderInstance.instance.identifier
                                               origin:DEPositionRelative
                                               anchor:CGPointZero
                                                 size:DESizeMake(_placeholderSize.width, _placeholderSize.height)
                                          naturalSize:std::nullopt
                                              margins:DEMarginsZero];
    return [DEVisualLayout possibleTargetsForLayer:adding inHierarchy:root selectedLayers:@[ selectVisualLayoutLayer ]];
  }
  return nil;
}

- (nullable DEVisualLayoutScenario *)_selectVisualLayoutCaseBasedOnMousePosition:(CGPoint)mousePosition
{
  DECanvasLayerModel *visualLayoutRoot = [self rootLayerForVisualLayout];
  if (visualLayoutRoot) {
    CGPoint convertedPoint = [_delegate convertPointInRenderer:mousePosition toLayerPatch:visualLayoutRoot];
    return [DEVisualLayout selectScenario:_visualLayoutCases
                   basedOnPointerPosition:DEPositionMake(convertedPoint.x, convertedPoint.y)];
  }
  return nil;
}

- (void)_applyVisualLayout:(DEVisualLayoutScenario *)aCase
{
  // It is possible that none of the possible scenarios apply. For instance, if the only possible parent
  // is the selected layer but we are not hovering it (outer parent has no layer, for instance)
  if (!aCase) {
    [self _revertToInitalState];
    [self _removePlaceholder];
    return;
  }

  DECanvasLayerModel *newParentForPlaceholder = _currentSelectedLayer;
  if (_parentOfSelectedLayer && (aCase.parent.identifier == _parentOfSelectedLayer.identifier)) {
    newParentForPlaceholder = _parentOfSelectedLayer;
  }

  // If we go from now showing any scenario to showing one we have to add the placeholder
  if (!_previousScenario) {
    [self _createAndInsertPlaceholderInto:[self _hierarchyModelFromLayer:newParentForPlaceholder]];
  }

  // if the placeholder has to change parents we revert to baseline to put the previous
  // praceholder parent to were it started
  if (_previousScenario && _currentScenario &&
      _previousScenario.parent.identifier != _currentScenario.parent.identifier) {
    [self _revertToInitalState];
  }

  [self _trackSetValueAnalytics:newParentForPlaceholder];

  DEFloatVec2 alignment = diamond::layout::convertContainerAlignmentToVec2(aCase.alignment);
  diamond::engine::FlexDirection direction = diamond::layout::convertContainerDirectionToFlexDirection(aCase.direction);
  DEValue *alignmentValue = [DEValue valueWithFloatVec2:alignment];
  DEValue *directionValue = [DEValue valueWithInteger:static_cast<DEInteger>(direction)];
  DEPatchContainer *currentContainer = _delegate.currentContainer;

  DELayer *currentPlaceHolderParentLH =
    [currentContainer.layerHierarchy findParentOfLayerWithIdentifier:_layoutPlaceholderInstance.instance.identifier];
  DEReportMustFixIfNil(currentPlaceHolderParentLH,
                       @"Couldn't find a parent of layer with id:%llu",
                       _layoutPlaceholderInstance.instance.identifier);

  if (!_previousScenario || _previousScenario.insertionPoint != aCase.insertionPoint ||
      currentPlaceHolderParentLH.identifier != aCase.parent.identifier) {
    auto newParentLayerHierarchy = [self _hierarchyModelFromLayer:newParentForPlaceholder];
    DEPatchContainer *patch = currentContainer;

    if (currentPlaceHolderParentLH.identifier == aCase.parent.identifier) {
      DELayer *updatedLayerHierarchy = [newParentLayerHierarchy
        modelByMovingSublayer:_layoutPlaceholderInstance.instance.identifier
                      toIndex:newParentLayerHierarchy.sublayers.count - 1 - aCase.insertionPoint];
      auto updatedRootLayerHierarchy =
        [currentContainer.layerHierarchy layerHierarchyByReplacingLayerWithId:newParentForPlaceholder.identifier
                                                                    withLayer:updatedLayerHierarchy];
      patch = [currentContainer modelByUpdatingLayerHierarchy:updatedRootLayerHierarchy];
    } else {
      DELayerHierarchy *updatedLayerHierarchy = [currentContainer.layerHierarchy
        layerHierarchyByTransferringSublayer:_layoutPlaceholderInstance.instance.identifier
                                          to:newParentLayerHierarchy.identifier
                                     atIndex:newParentLayerHierarchy.sublayers.count - aCase.insertionPoint];
      if (updatedLayerHierarchy) {
        patch = [currentContainer modelByUpdatingLayerHierarchy:updatedLayerHierarchy];
      }
    }

    NSDictionary<NSNumber *, DEValue *> *portV = @{
      @(newParentForPlaceholder.layoutDirectionProperty.layerPort.identifier) : directionValue,
      @(newParentForPlaceholder.layoutAlignmentProperty.layerPort.identifier) : alignmentValue
    };

    DEInsertionModel *im = [DEInsertionModel modelWithPatch:patch values:portV];
    im = [im insertionModelWithUndoBehavior:DEUndoBehaviorCoalesceWithNextAction];

    [self->_delegate insertInsertionModel:im priorityRenderer:self->_delegate.activeRenderer];
  } else {
    [self->_delegate setValue:alignmentValue
                      forPort:newParentForPlaceholder.layoutAlignmentProperty.layerPort.identifier];
    [self->_delegate setValue:directionValue
                      forPort:newParentForPlaceholder.layoutDirectionProperty.layerPort.identifier];
  }
}

- (void)_recordInitialState
{
  NSMutableDictionary<NSNumber *, DEValue *> *result = [NSMutableDictionary new];
  if (_currentSelectedLayer) {
    result[@(_currentSelectedLayer.layoutDirectionProperty.layerPort.identifier)] =
      [_delegate valueFromProperty:_currentSelectedLayer.layoutDirectionProperty];
    result[@(_currentSelectedLayer.layoutAlignmentProperty.layerPort.identifier)] =
      [_delegate valueFromProperty:_currentSelectedLayer.layoutAlignmentProperty];
  }
  if (_parentOfSelectedLayer) {
    result[@(_parentOfSelectedLayer.layoutDirectionProperty.layerPort.identifier)] =
      [_delegate valueFromProperty:_parentOfSelectedLayer.layoutDirectionProperty];
    result[@(_parentOfSelectedLayer.layoutAlignmentProperty.layerPort.identifier)] =
      [_delegate valueFromProperty:_parentOfSelectedLayer.layoutAlignmentProperty];
  }
  _initialState = result;
}

- (void)_revertToInitalState
{
  DEInsertionModel *mutation = _delegate.currentContainerInsertionModel;
  mutation = [mutation insertionModelWithValues:_initialState];
  mutation = [mutation insertionModelWithUndoBehavior:DEUndoBehaviorCoalesceWithNextAction];

  [self->_delegate insertInsertionModel:mutation priorityRenderer:self->_delegate.activeRenderer];
}

- (void)_trackSetValueAnalytics:(DECanvasLayerModel *)parent
{
  // Only send the value analytics for a particular prospective layout once. Since this happens a lot it could be very noisy
  // And just tracking one case is enough to understand the most common usage on this feature.
  if (!_valueAnalyticsAlreadySent) {
    _valueAnalyticsAlreadySent = YES;
    auto parentLayerHierarchy = [self _hierarchyModelFromLayer:parent];
    NSUInteger sublayerCount = parentLayerHierarchy.sublayers.count;
    if (sublayerCount > 2) {
      [DEVisualLayoutAnalytics trackReorder:DEVisualLayoutAnalyticsOperationAdd numberOfPatches:1];
    } else if (sublayerCount == 2) {
      [DEVisualLayoutAnalytics trackSetValue:DEVisualLayoutAnalyticsOperationAdd
                                  onPortName:parent.layoutDirectionProperty.layerPort.name
                             numberOfPatches:1];
    } else {
      [DEVisualLayoutAnalytics trackSetValue:DEVisualLayoutAnalyticsOperationAdd
                                  onPortName:parent.layoutAlignmentProperty.layerPort.name
                             numberOfPatches:1];
    }
  }
}

@end
