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

#import "DEMCPSetScopeOperation.h"

#import <EditorLib/DEInsertionModel+Mutations.h>
#import <EditorLib/DEModelController.h>
#import <EditorMCP/DEMCPEditResult.h>
#import <EditorMCP/DEMCPEditRun.h>
#import <EditorModel/DEInsertionModel.h>
#import <Model/DEPatchEditorData.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPatchModel+Classifications.h>
#import <Utils/DESafeAccess.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DEMCPSetScopeOperation

- (NSString *)name
{
  return @"setScope";
}

- (nullable NSString *)applyOperation:(NSDictionary<NSString *, id> *)operation
                          inContainer:(DEPatchContainer *)container
                                  run:(DEMCPEditRun *)run
{
  DEMCPEditResult<DEPatchInstance *> *const patchResult = [run patchForReference:operation[@"id"] ?: @""
                                                                     inContainer:container];
  DEPatchInstance *const patch = patchResult.value;
  if (!patch) {
    return patchResult.errorMessage;
  }
  if (!patch.isWirelessBroadcaster) {
    return patch.isWirelessReceiver
      ? @R"(a Receiver's scope follows its link: set its In[0] to { "from": "<local broadcaster>.Out[0]" } or { "global": "<name>" }.)"
      : @"only a Variable Broadcaster has a scope.";
  }
  NSString *const name = DESafeString(operation[@"scope"]);
  const BOOL global = [name isEqualToString:@"Global"];
  if (!global && ![name isEqualToString:@"Local"]) {
    return @R"(`scope` is "Local" or "Global".)";
  }
  const DEPatchEditorDataVariableScope scope =
    global ? DEPatchEditorDataVariableScope::Global : DEPatchEditorDataVariableScope::Local;
  if (patch.editorData.variableScope == scope) {
    return nil;
  }
  DEModelController *const modelController = run.modelController;
  DEInsertionModel *const insertionModel = [run insertionModelForContainer:container];
  if ([insertionModel changingScopeDisconnectsReceiversOfPatch:patch.identifier
                                                   composition:modelController.composition]) {
    return [NSString
      stringWithFormat:@"%@ has global receivers that no broadcaster above would reach, and making it Local asks the "
                       @"user whether to disconnect them: change it in the editor.",
                       patch.name];
  }
  return [run insert:[insertionModel changeVariableScope:scope
                                                forPatch:patch.identifier
                                             composition:modelController.composition]];
}

@end

NS_ASSUME_NONNULL_END
