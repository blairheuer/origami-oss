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

#import "DEMCPTidyUpOperation.h"

#import <EditorLib/DEContainerPatchLayouts.h>
#import <EditorLib/DEEditor.h>
#import <EditorLib/DEModelController.h>
#import <EditorMCP/DEMCPEditRun.h>
#import <EditorModel/DEInsertionModel.h>
#import <EditorUtils/DEPatchLayoutCoordinator.h>
#import <Model/DEPatchEditorData.h>
#import <Model/DEPatchEditorData+Mutations.h>
#import <Model/DEPatchGraph.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPatchModel+Mutations.h>
#import <Model/NSNumber+DEIdentifier.h>
#import <Utils/DESafeAccess.h>
#import <Utils/NSArray+DAdditions.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DEMCPTidyUpOperation

- (NSString *)name
{
  return @"tidyUp";
}

- (nullable NSString *)applyOperation:(NSDictionary<NSString *, id> *)operation
                          inContainer:(DEPatchContainer *)container
                                  run:(DEMCPEditRun *)run
{
  NSArray *const references = DESafeArray(operation[@"ids"]);
  if (operation[@"ids"] && references.count == 0) {
    return @"`ids` lists the patches to tidy up; leave it out to tidy up the whole container.";
  }
  NSMutableOrderedSet<NSNumber *> *const patches = [NSMutableOrderedSet orderedSet];
  for (id reference in references ?: @[]) {
    DEMCPEditResult<DEPatchInstance *> *const patchResult = [run patchForReference:reference inContainer:container];
    DEPatchInstance *const patch = patchResult.value;
    if (!patch) {
      return patchResult.errorMessage;
    }
    if (![DEContainerPatchLayouts isPatchShownInPatchEditor:patch]) {
      return [NSString stringWithFormat:@"%@ is not in the patch graph (a layer or a hidden patch).", reference];
    }
    [patches addObject:@(patch.identifier)];
  }
  if (!references) {
    for (DEPatchInstance *patch in container.patchGraph.patches) {
      if ([DEContainerPatchLayouts isPatchShownInPatchEditor:patch]) {
        [patches addObject:@(patch.identifier)];
      }
    }
  }
  if (patches.count == 0) {
    return nil;
  }
  if (run.insertionCount > 0) {
    return @"tidyUp measures the patch editor's views, which do not show this call's earlier changes yet: put it first in "
           @"the call, or in a call of its own.";
  }
  if (![run isContainerOnScreen:container]) {
    return @"tidyUp works in the container on screen, as in the patch editor: call show for this container first.";
  }
  id<DEPatchLayoutCoordinator> const patchEditor = run.modelController.editor.patchLayoutCoordinator;
  if (!patchEditor) {
    return @"tidyUp needs the document's patch editor, which is not open.";
  }
  DEInsertionModel *insertionModel = [patchEditor insertionModelForAutoLayout:[run insertionModelForContainer:container]
                                                                    selection:patches.array];
  if (!insertionModel) {
    return @"Origami's layout failed, so nothing moved. Try again, or tidy up fewer patches.";
  }
  // As the patch editor's Tidy Up does: what it laid out no longer waits for the automatic layout of new patches.
  NSMutableDictionary<NSNumber *, DEPatchInstance *> *const laidOut = [NSMutableDictionary dictionary];
  for (NSNumber *identifier in patches) {
    DEPatchInstance *const patch =
      [insertionModel.patch.patchGraph findPatchWithIdentifier:identifier.deIdentifierValue];
    DEPatchEditorData *const editorData = patch.editorData;
    if (patch && editorData.needsAutoLayout) {
      laidOut[identifier] = [patch modelByApplyingEditorData:[editorData withNeedsAutoLayout:NO]];
    }
  }
  if (laidOut.count > 0) {
    insertionModel = [insertionModel insertionModelWithPatch:[insertionModel.patch modelWithUpdates:laidOut]];
  }
  return [run insert:[insertionModel insertionModelWithFocus:nil]];
}

@end

NS_ASSUME_NONNULL_END
