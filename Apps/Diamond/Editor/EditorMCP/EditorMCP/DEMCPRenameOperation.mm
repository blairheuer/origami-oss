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

#import "DEMCPRenameOperation.h"

#import <EditorLib/DEInsertionModel+Mutations.h>
#import <EditorMCP/DEMCPEditRun.h>
#import <Model/DEPatchModel.h>
#import <Utils/DESafeAccess.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DEMCPRenameOperation

- (NSString *)name
{
  return @"rename";
}

- (nullable NSString *)applyOperation:(NSDictionary<NSString *, id> *)operation
                          inContainer:(DEPatchContainer *)container
                                  run:(DEMCPEditRun *)run
{
  NSString *const name = DESafeString(operation[@"name"]);
  if (name.length == 0) {
    return @"rename needs a non-empty `name`.";
  }
  DEMCPEditResult<DEPatchInstance *> *const patch = [run patchForReference:operation[@"id"] ?: @""
                                                               inContainer:container];
  if (!patch.value) {
    return patch.errorMessage;
  }
  return [run insert:[[run insertionModelForContainer:container] setName:name forPatch:patch.value.identifier]];
}

@end

NS_ASSUME_NONNULL_END
