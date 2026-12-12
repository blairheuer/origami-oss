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

#import "DECanvasValidateSelection.h"

#import <Model/DELayer+Utils.h>
#import <Model/DELayerHierarchy.h>
#import <Model/DEPatchEditorData.h>
#import <Model/DEPatchModel.h>
#import <Model/NSNumber+DEIdentifier.h>
#import <Utils/NSArray+DAdditions.h>

#pragma mark - Helper methods

static BOOL _recursivelyTestIfHierarchyisLocked(DEIdentifier identifier,
                                                NSSet<NSNumber *> *const lockedLayers,
                                                const DEPatchContainer *currentContainer)
{
  if ([lockedLayers containsObject:@(identifier)]) {
    return YES;
  } else if (identifier == DEIdentifierInvalid) {
    return NO;
  } else {
    DELayer *layerHierarchy = [currentContainer.layerHierarchy findParentOfLayerWithIdentifier:identifier];
    if (!layerHierarchy) {
      return NO;
    }
    return _recursivelyTestIfHierarchyisLocked(layerHierarchy.identifier, lockedLayers, currentContainer);
  }
}

static NSArray<NSNumber *> *_patchIdsSharingSameParent(const DEPatchContainer *currentContainer,
                                                       NSArray<NSNumber *> *const patchIds,
                                                       DEIdentifier parent)
{
  DELayer *parentLayer = [currentContainer.layerHierarchy find:parent];

  NSMutableSet<NSNumber *> *validLayerIdentifiers = [NSMutableSet new];

  void (^addValidLayers)(NSArray<DELayer *> *) = ^(NSArray<DELayer *> *layers) {
    [layers enumerateObjectsUsingBlock:^(DELayer *_Nonnull layer, NSUInteger idx, BOOL *_Nonnull stop) {
      [validLayerIdentifiers addObject:@(layer.identifier)];
    }];
  };

  addValidLayers(parentLayer.sublayers);
  addValidLayers(parentLayer.maskedLayers);

  return [patchIds filter:^BOOL(id obj) {
    return [validLayerIdentifiers containsObject:obj];
  }];
}

#pragma mark - Public methods

NSArray<NSNumber *> *validSelectedLayerIds(const DEPatchContainer *currentContainer,
                                           const NSArray<NSNumber *> *prospectiveSelection,
                                           const BOOL optionDragging,
                                           const DEIdentifier sharingParent)
{
  NSSet<NSNumber *> *lockedLayers = currentContainer.editorData.lockedLayers;
  NSArray<NSNumber *> *selectedIds =
    [prospectiveSelection objectsPassingTest:^BOOL(NSNumber *obj, NSUInteger idx, BOOL *stop) {
      // Don't select locked layers (or whose parent is locked) on canvas.
      return !_recursivelyTestIfHierarchyisLocked(obj.deIdentifierValue, lockedLayers, currentContainer);
    }];

  NSArray<NSNumber *> *validPatchIds;
  if (optionDragging) {
    // Special case here to ensure we only select layers sharing the same parent as duplicated layers
    validPatchIds = _patchIdsSharingSameParent(currentContainer, selectedIds, sharingParent);
  } else {
    // Just pass through the raw selection - this allows us to show proper bounding boxes when selecting layers across hierarchies in canvas
    NSSet<NSNumber *> *identifierSet = [NSSet setWithArray:selectedIds];
    validPatchIds = [selectedIds filter:^BOOL(NSNumber *obj) {
      return ![currentContainer.layerHierarchy areAnyAncestorsOfLayer:obj.deIdentifierValue
                                                      inIdentifierSet:identifierSet];
    }];
  }

  return validPatchIds;
}
