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

#import "DELayerToPatchesStateManager.h"

#import <DEReportObjC/DEReportObjC.h>
#import <EditorLib/DEPatchGraphNavigationBarView.h>
#import <EditorLib/DEPortValuesManager.h>
#import <Model/DEInstanceDiff.h>
#import <Model/DELayerPatchAssociationModel.h>
#import <Model/DEPatchEditorData.h>
#import <Model/DEPatchGraph.h>
#import <Model/DEPatchGraphDiff.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPatchModel+Classifications.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEPortModel.h>
#import <Model/DEValue.h>

@interface DELayerToPatchesStateManager () <DEPortValueObserver>
@end

@implementation DELayerToPatchesStateManager {
  __weak DEPortValuesManager *_portValuesManager;
  DEPatchContainer *_currentContainer;

  DELayerToPatchesState *_layerToPatchesState;

  DIdentifierMutableDictionary<NSMutableSet<DELayerPatchAssociationModel *> *> *_associationModelsByLayerId;
  NSMutableSet<DELayerPatchAssociationModel *> *_invalidLayerAssociationModels;
}

- (nonnull instancetype)initWithCurrentContainer:(DEPatchContainer *)currentContainer
                               portValuesManager:(DEPortValuesManager *)portValuesManager
{
  self = [super init];
  if (self) {
    _portValuesManager = portValuesManager;
    _currentContainer = currentContainer;
    _associationModelsByLayerId = [DIdentifierMutableDictionary new];
    _invalidLayerAssociationModels = [NSMutableSet new];

    for (DEPatchInstance *patch in currentContainer.patchGraph.patches) {
      [self _processPatchInstance:patch];
    }
  }
  return self;
}

- (BOOL)updateWithInsertedPatches:(NSSet<DEPatchInstance *> *)insertedPatches
{
  BOOL changed = NO;

  for (DEPatchInstance *patch in insertedPatches) {
    if ([self _processPatchInstance:patch]) {
      changed = YES;
    }
  }

  if (changed) {
    [self _invalidateLayerToPatchesState];
  }
  return changed;
}

- (BOOL)updateWithDeletedPatches:(NSSet<DEPatchInstance *> *)deletedPatches
{
  BOOL changed = NO;

  for (DEPatchInstance *patch in deletedPatches) {
    if (patch.isLayer) {
      // Add all port patches to _invalidLayerAssociationModels before removing them from _associationModelsByLayerId
      for (DELayerPatchAssociationModel *model in _associationModelsByLayerId[patch.identifier]) {
        if (model.portId != DEIdentifierInvalid) {
          if (![_invalidLayerAssociationModels containsObject:model]) {
            [_invalidLayerAssociationModels addObject:model];
            changed = YES;
          }
        }
      }

      const auto countBefore = _associationModelsByLayerId.count;
      [_associationModelsByLayerId removeEntriesForIdentifiers:[NSSet setWithObject:@(patch.identifier)]];
      if (countBefore > _associationModelsByLayerId.count) {
        changed = YES;
      }
    } else if (patch.isLayerBinding || patch.isLayerOutput) {
      if (const DEIdentifier layerId = patch.editorData.layerId) {
        if ([self _deleteLayerPatchAssociationModelWithLayerId:layerId patchId:patch.identifier]) {
          changed = YES;
        }
      }
    } else {
      if ([self _deletePatchInstanceWithLayerInputPorts:patch]) {
        changed = YES;
      }
    }
  }

  if (changed) {
    [self _invalidateLayerToPatchesState];
  }
  return changed;
}

- (BOOL)updateWithChangedPatches:(NSArray<DEInstanceDiff *> *)changedPatches
{
  BOOL changed = NO;

  for (DEInstanceDiff *patchGraphDiff in changedPatches) {
    // If port type or the number of ports is changed,
    // run this logic to add/remove port value observer accordingly.
    if ([self _deletePatchInstanceWithLayerInputPorts:patchGraphDiff.oldInstance]) {
      changed = YES;
    }

    if ([self _addPatchInstanceWithLayerInputPorts:patchGraphDiff.updatedInstance
                              associationModelType:patchGraphDiff.updatedInstance.isInteraction
                                ? DELayerPatchAssociationTypeInteractions
                                : DELayerPatchAssociationTypePorts]) {
      changed = YES;
    }

    // If a layer patch is completely replaced by another one, go through all
    // its binding patches and output patches to update the layer -> associationModel mapping.
    if ((patchGraphDiff.oldInstance.isLayerBinding || patchGraphDiff.oldInstance.isLayerOutput) &&
        (patchGraphDiff.updatedInstance.isLayerBinding || patchGraphDiff.updatedInstance.isLayerOutput) &&
        patchGraphDiff.oldInstance.editorData.layerId != patchGraphDiff.updatedInstance.editorData.layerId) {
      if ([self _deleteLayerPatchAssociationModelWithLayerId:patchGraphDiff.oldInstance.editorData.layerId
                                                     patchId:patchGraphDiff.oldInstance.identifier]) {
        changed = YES;
      }
      auto *const layerPatchAssociationModel = [[DELayerPatchAssociationModel alloc]
        initWithIdentifier:patchGraphDiff.updatedInstance.identifier
                    portId:DEIdentifierInvalid
                      type:patchGraphDiff.oldInstance.isLayerBinding ? DELayerPatchAssociationTypeBlueBindings
                                                                     : DELayerPatchAssociationTypeLayerOutputs];
      if ([self _addLayerPatchAssociationModel:layerPatchAssociationModel
                                       layerId:patchGraphDiff.updatedInstance.editorData.layerId]) {
        changed = YES;
      }
    }
  }

  if (changed) {
    [self _invalidateLayerToPatchesState];
  }
  return changed;
}

- (void)_invalidateLayerToPatchesState
{
  _layerToPatchesState = nil;
}

- (DELayerToPatchesState *)layerToPatchesState
{
  if (_layerToPatchesState == nil) {
    _layerToPatchesState =
      [[DELayerToPatchesState alloc] initWithAssociationModelsByLayerID:[_associationModelsByLayerId copy]
                                          invalidLayerAssociationModels:[_invalidLayerAssociationModels copy]];
  }
  return _layerToPatchesState;
}

- (void)setCurrentContainer:(DEPatchContainer *)currentContainer
{
  _currentContainer = currentContainer;
}

- (void)dealloc
{
  [_portValuesManager removeObserver:self];
}

#pragma mark - Private

- (BOOL)_processPatchInstance:(DEPatchInstance *)patch
{
  BOOL changed = NO;

  if (patch.isLayerBinding || patch.isLayerOutput) {
    if (const DEIdentifier layerId = patch.editorData.layerId) {
      auto *const layerPatchAssociationModel = [[DELayerPatchAssociationModel alloc]
        initWithIdentifier:patch.identifier
                    portId:DEIdentifierInvalid
                      type:patch.isLayerBinding ? DELayerPatchAssociationTypeBlueBindings
                                                : DELayerPatchAssociationTypeLayerOutputs];
      if ([self _addLayerPatchAssociationModel:layerPatchAssociationModel layerId:layerId]) {
        changed = YES;
      }
    }
  } else if (patch.isInteraction) {
    if ([self _addPatchInstanceWithLayerInputPorts:patch
                              associationModelType:DELayerPatchAssociationTypeInteractions]) {
      changed = YES;
    }
  } else {
    if ([self _addPatchInstanceWithLayerInputPorts:patch associationModelType:DELayerPatchAssociationTypePorts]) {
      changed = YES;
    }
  }

  return changed;
}

- (BOOL)_deleteLayerPatchAssociationModelWithLayerId:(DEIdentifier)layerId patchId:(DEIdentifier)patchId
{
  BOOL changed = NO;

  DELayerPatchAssociationModel *layerPatchAssociationModel;
  for (DELayerPatchAssociationModel *const model in _associationModelsByLayerId[layerId]) {
    if (model.identifier == patchId) {
      layerPatchAssociationModel = model;
    }
  }

  if (layerPatchAssociationModel && [_associationModelsByLayerId[layerId] containsObject:layerPatchAssociationModel]) {
    [_associationModelsByLayerId[layerId] removeObject:layerPatchAssociationModel];

    changed = YES;

    if (!_associationModelsByLayerId[layerId].count) {
      [_associationModelsByLayerId removeEntriesForIdentifiers:[NSSet setWithObject:@(layerId)]];
    }
  }

  return changed;
}

- (BOOL)_deletePatchInstanceWithLayerInputPorts:(DEPatchInstance *)patch
{
  BOOL changed = NO;

  for (DEPortModel *const port in patch.allInputPortsOfTypeLayer) {
    const DEIdentifier portId = port.identifier;
    if (portId != DEIdentifierInvalid) {
      DEValue *const value = _portValuesManager.portValues[@(portId)];
      if ([self _deleteLayerPatchAssociationModelWithLayerId:value.identifierValue patchId:patch.identifier]) {
        changed = YES;
      }
      [_portValuesManager removeObserver:self forPort:portId];
    }
  }

  // Update invalidLayerAssociationModels if needed
  NSMutableSet<DELayerPatchAssociationModel *> *modelsToBeRemoved = [NSMutableSet new];
  for (DELayerPatchAssociationModel *model in _invalidLayerAssociationModels) {
    if (model.identifier == patch.identifier) {
      [modelsToBeRemoved addObject:model];
    }
  }
  const auto countBefore = _invalidLayerAssociationModels.count;
  [_invalidLayerAssociationModels minusSet:modelsToBeRemoved];
  if (countBefore > _invalidLayerAssociationModels.count) {
    changed = YES;
  }

  return changed;
}

- (BOOL)_addPatchInstanceWithLayerInputPorts:(DEPatchInstance *)patch
                        associationModelType:(DELayerPatchAssociationType)associationModelType
{
  BOOL changed = NO;

  for (DEPortModel *const port in patch.allInputPortsOfTypeLayer) {
    const DEIdentifier portId = port.identifier;
    if (portId != DEIdentifierInvalid) {
      DEValue *const value = _portValuesManager.portValues[@(portId)];
      DEPatchInstance *const model = [_currentContainer findPatchWithIdentifier:value.identifierValue];

      // If layer exists or layer is None
      if (model || value.identifierValue == DEIdentifierInvalid) {
        auto *const layerPatchAssociationModel =
          [[DELayerPatchAssociationModel alloc] initWithIdentifier:patch.identifier
                                                            portId:portId
                                                              type:associationModelType];
        if ([self _addLayerPatchAssociationModel:layerPatchAssociationModel layerId:value.identifierValue]) {
          changed = YES;
        }
      } else {
        auto *const layerPatchAssociationModel =
          [[DELayerPatchAssociationModel alloc] initWithIdentifier:patch.identifier
                                                            portId:portId
                                                              type:associationModelType];
        if (![_invalidLayerAssociationModels containsObject:layerPatchAssociationModel]) {
          [_invalidLayerAssociationModels addObject:layerPatchAssociationModel];
          changed = YES;
        }
      }

      // Only listen to layer input port's value changes.
      [_portValuesManager addObserver:self forPort:portId];
    }
  }

  return changed;
}

- (BOOL)_addLayerPatchAssociationModel:(DELayerPatchAssociationModel *)layerPatchAssociationModel
                               layerId:(DEIdentifier)layerId
{
  BOOL changed = NO;

  if (!_associationModelsByLayerId[layerId]) {
    _associationModelsByLayerId[layerId] = [NSMutableSet setWithObject:layerPatchAssociationModel];
    changed = YES;
  } else if (![_associationModelsByLayerId[layerId] containsObject:layerPatchAssociationModel]) {
    [_associationModelsByLayerId[layerId] addObject:layerPatchAssociationModel];
    changed = YES;
  }

  return changed;
}

#pragma mark - DEPortValueObserver

- (void)portValuesManager:(DEPortValuesManager *)manager
       didChangePortValue:(DEValue *)value
        forPortIdentifier:(DEIdentifier)portId
{
  __block BOOL changed = NO;

  __block DEIdentifier oldLayerId;
  const BOOL isInteractionPatch = [_currentContainer findPatchForPortIdentifier:portId].isInteraction;
  const DEIdentifier patchId = [_currentContainer findPatchForPortIdentifier:portId].identifier;
  DELayerPatchAssociationModel *const modelToBeRemoved = [[DELayerPatchAssociationModel alloc]
    initWithIdentifier:patchId
                portId:portId
                  type:isInteractionPatch ? DELayerPatchAssociationTypeInteractions : DELayerPatchAssociationTypePorts];

  // Delete it from _invalidLayerAssociationModels if needed
  if ([_invalidLayerAssociationModels containsObject:modelToBeRemoved]) {
    [_invalidLayerAssociationModels removeObject:modelToBeRemoved];
    changed = YES;
  }

  [_associationModelsByLayerId enumerateObjects:^(DEIdentifier identifier,
                                                  NSMutableSet<DELayerPatchAssociationModel *> *associationModels,
                                                  BOOL *_Nonnull stop) {
    if ([associationModels containsObject:modelToBeRemoved]) {
      oldLayerId = identifier;
      [associationModels removeObject:modelToBeRemoved];
      changed = YES;
      *stop = YES;
    }
  }];

  if (!_associationModelsByLayerId[oldLayerId].count) {
    [_associationModelsByLayerId removeEntriesForIdentifiers:[NSSet setWithObject:@(oldLayerId)]];
  }

  auto *const layerPatchAssociationModel = [[DELayerPatchAssociationModel alloc]
    initWithIdentifier:patchId
                portId:portId
                  type:isInteractionPatch ? DELayerPatchAssociationTypeInteractions : DELayerPatchAssociationTypePorts];
  if ([self _addLayerPatchAssociationModel:layerPatchAssociationModel layerId:value.identifierValue]) {
    changed = YES;
  }

  if (changed) {
    [self _invalidateLayerToPatchesState];
    [self.delegate layerToPatchesStateHasChangedByPortValueChange];
  }
}

@end
