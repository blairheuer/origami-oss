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

#import "DEMCPUngroupComponentOperation.h"

#import <EditorLib/DEInsertionModel+Mutations.h>
#import <EditorLib/DEModelController.h>
#import <EditorMCP/DEMCPEditRun.h>
#import <EditorModel/DEInsertionModel.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPatchModel+Classifications.h>
#import <Utils/DESafeAccess.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DEMCPUngroupComponentOperation

- (NSString *)name
{
  return @"ungroupComponent";
}

- (nullable NSString *)applyOperation:(NSDictionary<NSString *, id> *)operation
                          inContainer:(DEPatchContainer *)container
                                  run:(DEMCPEditRun *)run
{
  NSArray *const references = DESafeArray(operation[@"ids"]);
  if (references.count == 0) {
    return @"ungroupComponent needs `ids`: the component instances to replace with their contents.";
  }
  DEModelController *const modelController = run.modelController;
  DEInsertionModel *insertionModel = [run insertionModelForContainer:container];
  for (id reference in references) {
    DEMCPEditResult<DEPatchInstance *> *const patchResult = [run patchForReference:reference inContainer:container];
    DEPatchInstance *const instance = patchResult.value;
    if (!instance) {
      return patchResult.errorMessage;
    }
    if (!instance.isComponent) {
      return [NSString
        stringWithFormat:@"%@ (%@) is not a component instance.", reference, instance.name ?: instance.prototype];
    }
    NSArray<NSNumber *> *addedPatchIDs = nil;
    NSError *error = nil;
    insertionModel = [insertionModel modelByDeconstructingInstanceWithIdentifier:instance.identifier
                                                                      mainLookup:modelController.mainLookup
                                                               portValuesManager:modelController.portValuesManager
                                                                outAddedPatchIDs:&addedPatchIDs
                                                                    invalidError:&error];
    if (error) {
      return [NSString stringWithFormat:@"%@ (%@) cannot be ungrouped: %@",
                                        reference,
                                        instance.name ?: instance.prototype,
                                        error.localizedDescription];
    }
  }
  return [run insert:[insertionModel insertionModelWithFocus:nil]];
}

@end

NS_ASSUME_NONNULL_END
