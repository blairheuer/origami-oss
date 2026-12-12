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

#import "DEMCPMaskOperation.h"

#import <EditorLib/DEInsertionModel+LayerArrangementMutations.h>
#import <EditorMCP/DEMCPEditRun.h>
#import <EditorMCP/DEMCPLayerPlacement.h>
#import <EditorModel/DEInsertionModel.h>
#import <Model/DELayer.h>
#import <Model/DELayerHierarchy.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPatchModel+Mutations.h>
#import <Model/NSNumber+DEIdentifier.h>
#import <Utils/DESafeAccess.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DEMCPMaskOperation

- (NSString *)name
{
  return @"mask";
}

- (nullable NSString *)applyOperation:(NSDictionary<NSString *, id> *)operation
                          inContainer:(DEPatchContainer *)container
                                  run:(DEMCPEditRun *)run
{
  DELayerHierarchy *hierarchy = container.layerHierarchy;
  id const reference = operation[@"id"];
  if (!reference) {
    return @"mask `id` needs the mask layer.";
  }
  DEMCPEditResult<NSArray<NSNumber *> *> *const maskResult = [DEMCPLayerPlacement layersForReferences:@[ reference ]
                                                                                          inContainer:container
                                                                                                  run:run];
  const DEIdentifier mask = maskResult.value.firstObject.deIdentifierValue;
  if (!hierarchy || !maskResult.value) {
    return [@"mask `id` " stringByAppendingString:maskResult.errorMessage ?: @"needs the mask layer."];
  }
  DEMCPEditResult<NSArray<NSNumber *> *> *const layersResult =
    [DEMCPLayerPlacement layersForReferences:operation[@"layers"] inContainer:container run:run];
  NSArray<NSNumber *> *const layers = layersResult.value;
  if (!layers) {
    return [@"mask `layers` " stringByAppendingString:layersResult.errorMessage ?: @""];
  }
  if ([hierarchy isLayerMasked:mask]) {
    return @"the mask is itself masked: unmask it first.";
  }
  const DEIdentifier maskParent = [hierarchy findParentOfLayerWithIdentifier:mask].identifier;
  for (NSNumber *layer in layers) {
    if (layer.deIdentifierValue == mask) {
      return @"a layer cannot mask itself.";
    }
    if ([hierarchy isLayerMasked:layer.deIdentifierValue]) {
      hierarchy = [hierarchy layerHierarchyByRemovingLayerFromMask:layer.deIdentifierValue] ?: hierarchy;
    }
    if ([hierarchy findParentOfLayerWithIdentifier:layer.deIdentifierValue].identifier != maskParent) {
      return @"masked layers sit beside their mask: moveLayers them into the mask's parent first.";
    }
  }
  DEInsertionModel *const unmasked = [[run insertionModelForContainer:container]
    insertionModelWithPatch:[container modelByUpdatingLayerHierarchy:hierarchy]];
  DEInsertionModel *const masked = [unmasked maskLayerID:mask withMaskedLayerIDs:layers];
  return masked ? [run insert:masked] : @"Origami could not make that mask.";
}

@end

NS_ASSUME_NONNULL_END
