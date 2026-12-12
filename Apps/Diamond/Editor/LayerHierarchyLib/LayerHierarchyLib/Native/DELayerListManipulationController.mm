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

#import "DELayerListManipulationController.h"

#import <optional>

#import <EditorLib/DEEditor.h>
#import <EditorLib/DEInsertionModel+Mutations.h>
#import <EditorLib/DEModelController.h>
#import <EditorLib/DEPatchContainer+ValuesForMovingLayers.h>
#import <EditorLib/DEPatchLibrary.h>
#import <EditorLib/DEPatchLibraryMain.h>
#import <EditorLib/DEPortValuesManager.h>
#import <Model/DECommonPorts.h>
#import <Model/DELayer.h>
#import <Model/DELayer+Mutations.h>
#import <Model/DELayer+Utils.h>
#import <Model/DELayerHierarchy.h>
#import <Model/DEPatchEditorData.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPatchModel+Mutations.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEPatchPrototypeNameLookup.h>
#import <Model/DEPortModel.h>
#import <DiamondPreferences/DEPreferences.h>
#import <Utils/NSArray+DAdditions.h>
#import <Utils/NSDictionary+DAdditions.h>
#import <Utils/NSEvent+DAdditions.h>
#import <Utils/NSString+DAdditions.h>

#import "DEFlattenedLayerHierarchyModel.h"

@implementation DELayerListManipulationController {
  __weak DEEditor *_editor;
  __weak DEPortValuesManager *_portValuesManager;
  __weak id<DEModelControllerBindingDataSource> _bindingDataSource;
}

- (instancetype)initWithEditor:(DEEditor *)editor
             portValuesManager:(DEPortValuesManager *)portValuesManager
             bindingDataSource:(id<DEModelControllerBindingDataSource> const)bindingDataSource
{
  self = [super init];
  if (!self) {
    return nil;
  }

  _editor = editor;
  _portValuesManager = portValuesManager;
  _bindingDataSource = bindingDataSource;

  return self;
}

#pragma mark - Rearranging

- (void)moveLayers:(NSArray<NSNumber *> *)layers
       toParentLayer:(NSNumber *)parentLayerIdentifier
             atIndex:(NSInteger)childIndex
  flattenedHierarchy:(DEFlattenedLayerHierarchyModel *)flattenedHierarchy
{
  DELayerHierarchy *_Nonnull layerHierarchy = flattenedHierarchy.layerHierarchy;

  NSArray<DEFlattenedLayerHierarchyLayer *> *draggedLayers =
    [layers map:^DEFlattenedLayerHierarchyLayer *(NSNumber *identifier) {
      return [flattenedHierarchy layerWithIdentifier:identifier];
    }];

  __block DEFlattenedLayerHierarchyLayer *parentLayer = [flattenedHierarchy layerWithIdentifier:parentLayerIdentifier];
  __block DELayer *parentLayerHierarchy = [layerHierarchy find:parentLayerIdentifier.deIdentifierValue];

  __block std::optional<NSUInteger> lastInsertedIndex = std::nullopt;
  __block DELayerHierarchy *newLayerHierarchyModel = layerHierarchy;

  // If this layer is being dropped directly on a group, it'll be appended to the top (visually) of the sublayers.
  __block NSUInteger insertionIndex = childIndex;
  if (insertionIndex == NSOutlineViewDropOnItemIndex) {
    insertionIndex = 0;
  }

  /**
   A lot of this logic works around what the layer above the current drop point is.
   If it's a mask, we'll insert the layers being dragged as masks.
   If it's not, we'll insert them as sublayers.
   */
  DEFlattenedLayerHierarchyLayer *layerAbove = ((insertionIndex > 0) ? parentLayer.sublayers[insertionIndex - 1] : nil);

  if (layerAbove.hasMask) {
    // Insert layers as masks.
    DEFlattenedLayerHierarchyLayer *maskingLayer = layerAbove.maskingLayer;

    insertionIndex = ([maskingLayer.maskedLayers indexOfObject:layerAbove] + 1);

    // If we're trying to insert the masking layer as a mask of itself, just ignore it and remove it from the dragged layers.
    draggedLayers = [draggedLayers filter:^BOOL(DEFlattenedLayerHierarchyLayer *layer) {
      return (layer.identifier.deIdentifierValue != maskingLayer.identifier.deIdentifierValue);
    }];

    /**
     Iterate over all the dragged layers and insert them as masked layers. We unmask them first, and then re-insert them.
     If they're not changing parents, we offset their insertion by one (since they were previously removed).
    */
    [draggedLayers enumerateObjectsUsingBlock:^(DEFlattenedLayerHierarchyLayer *layer, NSUInteger idx, BOOL *stop) {
      BOOL maskedLayerIsBeingRearranged = NO;
      if (layer.hasMask) {
        newLayerHierarchyModel =
          [newLayerHierarchyModel layerHierarchyByRemovingLayerFromMask:layer.identifier.deIdentifierValue];

        if (layer.maskingLayer.identifier.deIdentifierValue == maskingLayer.identifier.deIdentifierValue) {
          maskedLayerIsBeingRearranged = YES;
        }
      }

      parentLayerHierarchy = [newLayerHierarchyModel find:layer.parent.identifier.deIdentifierValue];

      // If we already inserted something, the insertion index is just the next index after the last one inserted.
      if (lastInsertedIndex.has_value()) {
        insertionIndex = lastInsertedIndex.value() + 1;
      }

      // Since we removed this mask, and we're reinserting it, the offset to insert will need to be adjusted by 1.
      if (maskedLayerIsBeingRearranged) {
        insertionIndex -= 1;
      }

      // If this layer isn't a mask, remove it from its parent.
      parentLayerHierarchy =
        [parentLayerHierarchy modelWithSublayers:[parentLayerHierarchy.sublayers filter:^BOOL(DELayer *l) {
                                return (l.identifier != layer.identifier.deIdentifierValue);
                              }]];
      newLayerHierarchyModel =
        [newLayerHierarchyModel layerHierarchyByReplacingLayerWithId:parentLayerHierarchy.identifier
                                                           withLayer:parentLayerHierarchy];

      DELayer *maskingLayerHierarchy = [newLayerHierarchyModel find:maskingLayer.identifier.deIdentifierValue];

      // Add this layer as being masked by the masking layer.
      NSMutableArray<DELayer *> *maskedLayers = [maskingLayerHierarchy.maskedLayers mutableCopy];
      [maskedLayers insertObject:[layerHierarchy find:layer.identifier.deIdentifierValue] atIndex:insertionIndex];
      maskingLayerHierarchy = [maskingLayerHierarchy modelWithMaskedLayers:maskedLayers];

      newLayerHierarchyModel =
        [newLayerHierarchyModel layerHierarchyByReplacingLayerWithId:maskingLayerHierarchy.identifier
                                                           withLayer:maskingLayerHierarchy];

      // Cache the last inserted index to make subsequent invocations faster.
      lastInsertedIndex = insertionIndex;
    }];
  } else {
    if (layerAbove != nil) {
      insertionIndex = [parentLayerHierarchy.sublayers
                         indexOfObjectPassingTest:^BOOL(DELayer *_Nonnull obj, NSUInteger idx, BOOL *_Nonnull stop) {
                           return obj.identifier == layerAbove.identifier.deIdentifierValue;
                         }] +
        1;
    } else {
      insertionIndex = 0;
    }

    __block NSMutableDictionary<NSNumber *, NSArray<NSNumber *> *> *masksToRestore = [NSMutableDictionary dictionary];

    // Insert layers as layers.
    [draggedLayers enumerateObjectsUsingBlock:^(DEFlattenedLayerHierarchyLayer *layer, NSUInteger idx, BOOL *stop) {
      if (layer.isMask) {
        NSArray<DEFlattenedLayerHierarchyLayer *> *maskedLayersToRestore =
          [layer.maskedLayers filter:^BOOL(DEFlattenedLayerHierarchyLayer *l) {
            return [draggedLayers containsObject:l];
          }];

        if (maskedLayersToRestore.count > 0) {
          masksToRestore[layer.identifier] = [maskedLayersToRestore map:^NSNumber *(DEFlattenedLayerHierarchyLayer *l) {
            return l.identifier;
          }];
        }

        newLayerHierarchyModel =
          [newLayerHierarchyModel layerHierarchyByUnmaskingLayer:layer.identifier.deIdentifierValue];
      }

      // Remove mask (if it has one).
      BOOL layerHadMask = NO;
      if (layer.hasMask) {
        layerHadMask = YES;
        newLayerHierarchyModel =
          [newLayerHierarchyModel layerHierarchyByRemovingLayerFromMask:layer.identifier.deIdentifierValue];
      }

      parentLayerHierarchy = [newLayerHierarchyModel find:parentLayer.identifier.deIdentifierValue];

      // If we already inserted something, the insertion index is just the next index after the last one inserted.
      if (lastInsertedIndex.has_value()) {
        insertionIndex = lastInsertedIndex.value() + 1;
      }

      // This follows similar logic as above, if we're rearranging this layer its offset will be 1 less than the index.
      const BOOL shareSameParent = ([layer.parent.identifier isEqualToNumber:parentLayerIdentifier]);
      if (shareSameParent) {
        const NSInteger fromIndex = [parentLayerHierarchy.sublayers
          indexOfObjectPassingTest:^BOOL(DELayer *_Nonnull obj, NSUInteger _idx, BOOL *_Nonnull _stop) {
            return obj.identifier == layer.identifier.deIdentifierValue;
          }];
        // If the layer had a mask, it is being promoted to a non-masked layer, which means we don't need to consider this offset.
        if ((fromIndex < insertionIndex) && !layerHadMask) {
          insertionIndex -= 1;
        }

        // Only move the layer if it needs to move.
        if ((insertionIndex > parentLayerHierarchy.sublayers.count) ||
            (parentLayerHierarchy.sublayers[insertionIndex].identifier != layer.identifier.deIdentifierValue)) {
          parentLayerHierarchy = [parentLayerHierarchy modelByMovingSublayer:layer.identifier.deIdentifierValue
                                                                     toIndex:insertionIndex];
          newLayerHierarchyModel =
            [newLayerHierarchyModel layerHierarchyByReplacingLayerWithId:parentLayer.identifier.deIdentifierValue
                                                               withLayer:parentLayerHierarchy];
        }
      } else {
        newLayerHierarchyModel =
          [newLayerHierarchyModel layerHierarchyByTransferringSublayer:layer.identifier.deIdentifierValue
                                                                    to:parentLayer.identifier.deIdentifierValue
                                                               atIndex:insertionIndex];
        parentLayerHierarchy = [newLayerHierarchyModel find:parentLayer.identifier.deIdentifierValue];
      }

      lastInsertedIndex = insertionIndex;
    }];

    // Restore any masks that were previously removed.
    [masksToRestore enumerateKeysAndObjectsUsingBlock:^(
                      NSNumber *maskingLayerIdentifer, NSArray<NSNumber *> *maskedLayerIdentifiers, BOOL *stop) {
      DELayer *maskingLayer = [newLayerHierarchyModel find:maskingLayerIdentifer.deIdentifierValue];
      DELayer *maskingLayerParent = [newLayerHierarchyModel findParentOfLayerWithIdentifier:maskingLayer.identifier];

      NSMutableArray<DELayer *> *maskedLayers = [NSMutableArray array];

      maskingLayerParent = [maskingLayerParent modelByFilteringLayerHierarchy:^BOOL(DELayer *l) {
        if ([maskedLayerIdentifiers containsObject:@(l.identifier)]) {
          [maskedLayers addObject:l];
          return NO;
        } else {
          return YES;
        }
      }];

      maskingLayer = [maskingLayer
        modelWithMaskedLayers:[(maskingLayer.sublayers ?: @[]) arrayByAddingObjectsFromArray:maskedLayers]];

      maskingLayerParent = [maskingLayerParent replaceLayerWithIdentifier:maskingLayer.identifier
                                                                withLayer:maskingLayer];

      newLayerHierarchyModel =
        [newLayerHierarchyModel layerHierarchyByReplacingLayerWithId:maskingLayerParent.identifier
                                                           withLayer:maskingLayerParent];
    }];
  }

  // Early return if no changes happened.
  if (layerHierarchy == newLayerHierarchyModel) {
    return;
  }

  // Insert the changes to the layer hierarchy.
  DEInsertionModel *newInsertionModel = _editor.currentContainerInsertionModel;

  NSArray<NSNumber *> *sublayerPatchesId = [draggedLayers map:^id(DEFlattenedLayerHierarchyLayer *row) {
    return row.identifier;
  }];

  auto newValues = [newInsertionModel.patch updatedValuesForMoving:sublayerPatchesId
                                                          toParent:parentLayerIdentifier.deIdentifierValue
                                                 rendererInspector:_rendererInspector
                                                 bindingDataSource:_bindingDataSource
                                                 portValuesManager:_portValuesManager
                                                        mainLookup:_editor.modelController.mainLookup];

  newInsertionModel = [newInsertionModel
    insertionModelWithValues:[(newInsertionModel.values ?: @{}) dictionaryByAddingDictionary:newValues]];
  newInsertionModel = [newInsertionModel
    insertionModelWithPatch:[newInsertionModel.patch modelByUpdatingLayerHierarchy:[newLayerHierarchyModel reversed]]];
  [_editor insertInsertionModel:newInsertionModel];
}

#pragma mark - Renaming

- (void)renameLayer:(DEIdentifier)layerIdentifier toTitle:(NSString *)title
{
  DEInsertionModel *current = _editor.currentContainerInsertionModel;
  DEPatchInstance *layer = [current.patch findPatchWithIdentifier:layerIdentifier];
  // No sense in changing a name if there's nothing to change.
  if ([layer.name isEqualToString:title]) {
    return;
  }

  if (!title.hasContentOtherThanWhitespaces) {
    title = [_editor.modelController.prototypeNameLookup nameForPatch:layer] ?: @"";
  }

  layer = [layer modelByChangingName:title];

  current = [current modelByUpdatingSubpatch:layer];

  [_editor insertInsertionModel:current];
}

#pragma mark - Locking

- (void)setLayer:(DEIdentifier)layerIdentifier locked:(BOOL)locked
{
  [_editor layer:layerIdentifier setLocked:locked];
}

- (void)setLayers:(NSArray<NSNumber *> *)layerIdentifiers locked:(BOOL)locked
{
  [layerIdentifiers enumerateObjectsUsingBlock:^(NSNumber *layerIdentifier, NSUInteger idx, BOOL *stop) {
    [self->_editor layer:layerIdentifier.deIdentifierValue setLocked:locked];
  }];
}

- (BOOL)isLayerLocked:(DEIdentifier)layerIdentifier
{
  NSSet<NSNumber *> *lockedLayers = _editor.currentContainerInsertionModel.patch.editorData.lockedLayers;
  return [lockedLayers containsObject:@(layerIdentifier)];
}

#pragma mark - Hiding

- (void)setLayer:(DEIdentifier)layerIdentifier enabled:(BOOL)enabled
{
  [_editor layer:layerIdentifier setEnabled:enabled];
}

- (void)setLayers:(NSArray<NSNumber *> *)layerIdentifiers enabled:(BOOL)enabled
{
  [layerIdentifiers enumerateObjectsUsingBlock:^(NSNumber *layerIdentifier, NSUInteger idx, BOOL *stop) {
    [self->_editor layer:layerIdentifier.deIdentifierValue setEnabled:enabled];
  }];
}

- (BOOL)isLayerEnabled:(DEIdentifier)layerIdentifier
{
  DEPatchInstance *layer = [_editor.currentContainerInsertionModel.patch findPatchWithIdentifier:layerIdentifier];
  if (layer == nil) {
    // If it doesn't exist, we assume it to be enabled (as it may be being inserted asynchronously).
    return YES;
  }

  DEPortModel *enabledPort = [layer findInputPortWithTag:DELayerPortTag::Enable];
  // If the enabled port doesn't exist, we just assume that it's enabled.
  if (enabledPort == nil) {
    return YES;
  }

  return [([_portValuesManager readValueForPort:enabledPort ofPatch:layer] ?: enabledPort.defaultValue) boolValue];
}

@end
