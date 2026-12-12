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

#import "DEInsertionModel+Deleting.h"

#import <EditorLib/DEEditorFocus+Constructors.h>
#import <EditorRemodel/DEEditorFocus.h>
#import <Model/DELayer.h>
#import <Model/DELayerHierarchy.h>
#import <Model/DEPatchGraph.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPatchModel+Classifications.h>
#import <Model/DEPatchModel+Mutations.h>
#import <Utils/NSArray+DAdditions.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DEInsertionModel (Deleting)

- (nullable DEInsertionModel *)modelByDeletingPatches:(NSArray<NSNumber *> *)patchIdentifiers
{
  DEPatchContainer *const container = self.patch;
  NSArray<DEPatchInstance *> *const patchesToDelete =
    [container.patchGraph findPatchesWithIdentifiers:patchIdentifiers];

  // A Virtual Sublayer can only go with the layer that holds it.
  for (DEPatchInstance *patch in patchesToDelete) {
    if (!patch.isVirtualLayer) {
      continue;
    }
    DELayer *const parentLayer = [container.layerHierarchy findParentOfLayerWithIdentifier:patch.identifier];
    if (parentLayer && ![patchIdentifiers containsObject:@(parentLayer.identifier)]) {
      return nil;
    }
  }

  NSSet<NSNumber *> *deletedIdentifiers = nil;
  DEPatchContainer *const updatedContainer = [container modelByDeletingPatchesWithIdentifiers:patchIdentifiers
                                                                        outDeletedIdentifiers:&deletedIdentifiers];
  DEInsertionModel *result = [self insertionModelWithPatch:updatedContainer];

  NSSet<NSString *> *const virtualPrototypesToDelete = [[container.patchGraph
    findPatchesWithIdentifiers:deletedIdentifiers.allObjects ?: @[]] mapToSet:^id _Nullable(DEPatchInstance *patch) {
    return patch.isVirtualLayer ? patch.prototype : nil;
  }];
  if (virtualPrototypesToDelete.count > 0) {
    result = [[result insertionModelWithDeletedComponents:virtualPrototypesToDelete
                                                    focus:[DEEditorFocus layers]] insertionModelWithFocus:self.focus];
  }
  return result;
}

@end

NS_ASSUME_NONNULL_END
