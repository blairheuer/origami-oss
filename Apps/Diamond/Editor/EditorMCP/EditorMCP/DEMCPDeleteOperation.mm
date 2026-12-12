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

#import "DEMCPDeleteOperation.h"

#import <EditorLib/DEEditor.h>
#import <EditorLib/DEEditorFocus+AfterDeletion.h>
#import <EditorLib/DEInsertionModel+Deleting.h>
#import <EditorLib/DEModelController.h>
#import <EditorMCP/DEMCPEditRun.h>
#import <EditorModel/DEInsertionModel.h>
#import <Model/DEPatchGraph.h>
#import <Model/DEPatchModel.h>
#import <Utils/DESafeAccess.h>
#import <Utils/NSArray+DAdditions.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DEMCPDeleteOperation

- (NSString *)name
{
  return @"delete";
}

- (nullable NSString *)applyOperation:(NSDictionary<NSString *, id> *)operation
                          inContainer:(DEPatchContainer *)container
                                  run:(DEMCPEditRun *)run
{
  NSArray *const references = DESafeArray(operation[@"ids"]);
  if (references.count == 0) {
    return @"delete needs `ids`, the patches and layers to delete.";
  }
  NSArray<DEMCPEditResult<DEPatchInstance *> *> *const patches = [references map:^id(id reference) {
    return [run patchForReference:reference inContainer:container];
  }];
  DEMCPEditResult *const missing =
    [patches de_firstObjectPassingTest:^BOOL(DEMCPEditResult *patch, NSUInteger idx, BOOL *stop) {
      return patch.value == nil;
    }];
  if (missing) {
    return missing.errorMessage;
  }
  NSArray<NSNumber *> *const identifiers = [patches map:^id(DEMCPEditResult<DEPatchInstance *> *patch) {
    return @(patch.value.identifier);
  }];
  DEInsertionModel *insertionModel = [[run insertionModelForContainer:container] modelByDeletingPatches:identifiers];
  if (!insertionModel) {
    return @"A Virtual Sublayer can only be deleted together with the layer that holds it.";
  }
  // When the user is looking at the container, the selection drops what was deleted, as Delete does.
  DEEditor *const editor = run.modelController.editor;
  if (editor.currentContainer.identifier == container.identifier && editor.focus) {
    DEPatchGraph *const remaining = insertionModel.patch.patchGraph;
    NSArray<NSNumber *> *const deleted = [container.patchGraph.patches map:^id _Nullable(DEPatchInstance *patch) {
      return [remaining findPatchWithIdentifier:patch.identifier] ? nil : @(patch.identifier);
    }];
    insertionModel = [insertionModel insertionModelWithFocus:[editor.focus findFocusAfterDeletingPatches:deleted
                                                                                      inCurrentContainer:container]];
  }
  return [run insert:insertionModel];
}

@end

NS_ASSUME_NONNULL_END
