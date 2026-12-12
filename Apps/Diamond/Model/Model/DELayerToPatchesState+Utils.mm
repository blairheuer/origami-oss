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

#import "DELayerToPatchesState+Utils.h"

#import <DEReportObjC/DEReportObjC.h>
#import <Model/DEPatchGraphSearchFilterCategory.h>

@implementation DELayerToPatchesState (Utils)

- (NSSet<NSNumber *> *)associatedPatchIdsForLayerId:(DEIdentifier)layerId
{
  NSMutableSet<NSNumber *> *const patchIds = [NSMutableSet new];
  for (DELayerPatchAssociationModel *model in self.associationModelsByLayerID[layerId]) {
    [patchIds addObject:@(model.identifier)];
  }

  return [patchIds copy];
}

- (NSSet<NSNumber *> *)associatedPatchIdsForInvalidLayer
{
  NSMutableSet<NSNumber *> *const patchIds = [NSMutableSet new];
  for (DELayerPatchAssociationModel *model in self.invalidLayerAssociationModels) {
    [patchIds addObject:@(model.identifier)];
  }

  return [patchIds copy];
}

- (NSSet<NSNumber *> *)layerIdsWithAssociatedPatches
{
  NSMutableSet<NSNumber *> *const patchIds = [NSMutableSet new];
  [self.associationModelsByLayerID enumerateObjects:^(DEIdentifier identifier,
                                                      NSSet<DELayerPatchAssociationModel *> *layerPatchAssociationModel,
                                                      BOOL *_Nonnull stop) {
    [patchIds addObject:@(identifier)];
  }];

  return [patchIds copy];
}

- (NSArray<NSNumber *> *)associatedPatchIdsWithFilterCategories:(NSArray<NSNumber *> *)filterCategories
                                                        layerId:(std::optional<DEIdentifier>)layerId
{
  NSMutableArray<DELayerPatchAssociationModel *> *const patchModels = [NSMutableArray new];
  void (^addFilteredPatchModels)(NSSet<DELayerPatchAssociationModel *> *) =
    ^void(NSSet<DELayerPatchAssociationModel *> *models) {
      for (DELayerPatchAssociationModel *model in models) {
        const DEPatchGraphSearchFilterCategory filterCategory =
          [self _convertAssociationModelTypeToSearchFilterCategory:model.type];
        if ([filterCategories containsObject:@(filterCategory)]) {
          [patchModels addObject:model];
        }
      }
    };

  if (layerId.has_value()) {
    NSSet<DELayerPatchAssociationModel *> *models;
    if (layerId.value() == kInvalidLayerID) {
      models = self.invalidLayerAssociationModels;
    } else {
      models = self.associationModelsByLayerID[layerId.value()];
    }

    // If there's only one filter and it's layer filter
    if (filterCategories.count == 1 &&
        static_cast<DEPatchGraphSearchFilterCategory>([filterCategories firstObject].unsignedIntValue) ==
          DEPatchGraphSearchFilterCategoryLayer) {
      [patchModels addObjectsFromArray:[models allObjects]];
    } else {
      addFilteredPatchModels(models);
    }
  } else {
    [self.associationModelsByLayerID
      enumerateObjects:^(DEIdentifier identifier,
                         NSSet<DELayerPatchAssociationModel *> *layerPatchAssociationModels,
                         BOOL *_Nonnull stop) {
        addFilteredPatchModels(layerPatchAssociationModels);
      }];
    addFilteredPatchModels(self.invalidLayerAssociationModels);
  }

  // Sort the patch model first by type, the order should be: interaction -> layer outputs -> ports -> blue bindings
  NSSortDescriptor *const sortDescriptor = [[NSSortDescriptor alloc] initWithKey:@"type" ascending:YES];
  [patchModels sortUsingDescriptors:@[ sortDescriptor ]];

  // Use NSOrderedSet to remove any duplicate ids while preserving the order of the sorted array.
  NSMutableOrderedSet<NSNumber *> *const patchIds = [NSMutableOrderedSet new];
  for (DELayerPatchAssociationModel *model in patchModels) {
    [patchIds addObject:@(model.identifier)];
  }

  return [patchIds array];
}

- (DEPatchGraphSearchFilterCategory)_convertAssociationModelTypeToSearchFilterCategory:
  (DELayerPatchAssociationType)associationModelType
{
  switch (associationModelType) {
    case DELayerPatchAssociationTypeBlueBindings:
      return DEPatchGraphSearchFilterCategoryProperties;
    case DELayerPatchAssociationTypeInteractions:
      return DEPatchGraphSearchFilterCategoryInteractions;
    case DELayerPatchAssociationTypeLayerOutputs:
      return DEPatchGraphSearchFilterCategoryLayerOutputs;
    case DELayerPatchAssociationTypePorts:
      return DEPatchGraphSearchFilterCategoryPorts;
    default:
      DE_SWITCH_UNEXPECTED_VALUE_REPORT_AND_ABORT(DELayerPatchAssociationType, associationModelType);
  }
}

@end
