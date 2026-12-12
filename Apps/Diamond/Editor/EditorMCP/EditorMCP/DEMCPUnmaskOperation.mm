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

#import "DEMCPUnmaskOperation.h"

#import <EditorLib/DEInsertionModel+LayerArrangementMutations.h>
#import <EditorMCP/DEMCPEditRun.h>
#import <EditorMCP/DEMCPLayerPlacement.h>
#import <EditorModel/DEInsertionModel.h>
#import <Model/DELayerHierarchy.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPatchModel+Mutations.h>
#import <Model/NSNumber+DEIdentifier.h>
#import <Utils/DESafeAccess.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DEMCPUnmaskOperation

- (NSString *)name
{
  return @"unmask";
}

- (nullable NSString *)applyOperation:(NSDictionary<NSString *, id> *)operation
                          inContainer:(DEPatchContainer *)container
                                  run:(DEMCPEditRun *)run
{
  DELayerHierarchy *const hierarchy = container.layerHierarchy;
  id const reference = operation[@"id"];
  if (!reference) {
    return @"unmask `id` needs a mask or a masked layer.";
  }
  DEMCPEditResult<NSArray<NSNumber *> *> *const layerResult = [DEMCPLayerPlacement layersForReferences:@[ reference ]
                                                                                           inContainer:container
                                                                                                   run:run];
  if (!hierarchy || !layerResult.value) {
    return [@"unmask `id` " stringByAppendingString:layerResult.errorMessage ?: @"needs a mask or a masked layer."];
  }
  const DEIdentifier layer = layerResult.value.firstObject.deIdentifierValue;
  DEInsertionModel *const insertionModel = [run insertionModelForContainer:container];
  if ([hierarchy isLayerMask:layer]) {
    DEInsertionModel *const unmasked = [insertionModel unsetAsMaskWithLayerId:layer];
    return unmasked ? [run insert:unmasked] : @"Origami could not release that mask.";
  }
  if ([hierarchy isLayerMasked:layer]) {
    DELayerHierarchy *const updated = [hierarchy layerHierarchyByRemovingLayerFromMask:layer];
    return updated
      ? [run insert:[insertionModel insertionModelWithPatch:[container modelByUpdatingLayerHierarchy:updated]]]
      : @"Origami could not take that layer out of its mask.";
  }
  return @"that layer is neither a mask nor masked.";
}

@end

NS_ASSUME_NONNULL_END
