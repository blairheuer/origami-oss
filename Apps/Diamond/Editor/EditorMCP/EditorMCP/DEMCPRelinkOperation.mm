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

#import "DEMCPRelinkOperation.h"

#import <EditorLib/DEInsertionModel+Mutations.h>
#import <EditorLib/DEModelController.h>
#import <EditorLib/DEPatchLibrary.h>
#import <EditorMCP/DEMCPEditRun.h>
#import <EditorModel/DEInsertionModel.h>
#import <Model/DEComposition.h>
#import <Model/DEPatchEditorData.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPatchModel+Classifications.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DEMCPRelinkOperation

- (NSString *)name
{
  return @"relink";
}

- (nullable NSString *)applyOperation:(NSDictionary<NSString *, id> *)operation
                          inContainer:(DEPatchContainer *)container
                                  run:(DEMCPEditRun *)run
{
  DEMCPEditResult<DEPatchInstance *> *const patchResult = [run patchForReference:operation[@"id"] ?: [NSNull null]
                                                                     inContainer:container];
  DEPatchInstance *const instance = patchResult.value;
  if (!instance) {
    return patchResult.errorMessage;
  }
  // As the editor's canRelinkPatch:.
  DEModelController *const modelController = run.modelController;
  DEComposition *const composition = modelController.composition;
  NSString *const unlinkedFrom = instance.editorData.unlinkedPrototype;
  const BOOL fromDocumentComponent =
    instance.isUnlinkedFromLibrary && [composition hasDocumentComponentWithPrototype:unlinkedFrom];
  const BOOL fromExternalComponent = unlinkedFrom.length > 0 &&
    ([composition externalComponentWithPrototype:unlinkedFrom] != nil ||
     [modelController.patchLibrary defaultMainForPrototype:unlinkedFrom] != nil);
  if (!fromDocumentComponent && !fromExternalComponent) {
    return [NSString
      stringWithFormat:@"%@ (%@) was not unlinked from a component that is still in the document or the library.",
                       operation[@"id"],
                       instance.name ?: instance.prototype];
  }
  NSArray<DEPatchInstance *> *relinkedPatches = nil;
  DEInsertionModel *const relinked =
    [[run insertionModelForContainer:container] relinkComponentInstance:instance.identifier
                                                        modelController:modelController
                                                        relinkedPatches:&relinkedPatches];
  if (relinkedPatches.count == 0) {
    return [NSString stringWithFormat:@"Origami could not relink %@.", operation[@"id"]];
  }
  return [run insert:[relinked insertionModelWithFocus:nil]];
}

@end

NS_ASSUME_NONNULL_END
