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

#import "DEMCPSetPortCountOperation.h"

#import <EditorMCP/DEMCPEditRun.h>
#import <EditorModel/DEInsertionModel.h>
#import <Model/DEPatchEditorData.h>
#import <Model/DEPatchEditorData+Defines.h>
#import <Model/DEPatchInstance+TypeVariance.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPatchModel+Classifications.h>
#import <Model/DEPatchModel+Mutations.h>
#import <Utils/DESafeAccess.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DEMCPSetPortCountOperation

- (NSString *)name
{
  return @"setPortCount";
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
  NSNumber *const inputs = DESafeNumber(operation[@"inputs"]);
  NSNumber *const outputs = DESafeNumber(operation[@"outputs"]);
  if ((inputs == nil) == (outputs == nil)) {
    return @"setPortCount takes `inputs` or `outputs`: how many of the patch's repeating ports it has.";
  }
  const BOOL changesInputs = inputs != nil;
  NSNumber *const count = inputs ?: outputs;
  DEPatchEditorData *const editorData = patch.editorData;
  if (changesInputs ? !patch.hasInputCountVariance : !patch.hasOutputCountVariance) {
    return [NSString stringWithFormat:@"%@'s %@ cannot be added or removed%@.",
                                      patch.name ?: patch.prototype,
                                      changesInputs ? @"inputs" : @"outputs",
                                      (changesInputs ? patch.hasOutputCountVariance : patch.hasInputCountVariance)
                                        ? (changesInputs ? @" (its outputs can)" : @" (its inputs can)")
                                        : @""];
  }
  const NSInteger minimum =
    (changesInputs ? editorData.inputCountMin : editorData.outputCountMin) ?: defaultPortCountMin;
  const NSInteger maximum =
    (changesInputs ? editorData.inputCountMax : editorData.outputCountMax) ?: defaultPortCountMax;
  if (count.doubleValue != floor(count.doubleValue) || count.integerValue < minimum || count.integerValue > maximum) {
    return [NSString stringWithFormat:@"%@ goes from %ld to %ld for this patch.",
                                      changesInputs ? @"`inputs`" : @"`outputs`",
                                      static_cast<long>(minimum),
                                      static_cast<long>(maximum)];
  }
  const NSUInteger newCount = count.unsignedIntegerValue;
  if (newCount == (changesInputs ? patch.variableInputPortCount : patch.variableOutputPortCount)) {
    return nil;
  }
  DEPatchInstance *const changed = changesInputs ? [patch modelByChangingInputPortCountTo:newCount]
                                                 : [patch modelByChangingOutputPortCountTo:newCount];
  return [run insert:[[run insertionModelForContainer:container]
                       insertionModelWithPatch:[container modelByReplacingPatch:patch withPatch:changed]]];
}

@end

NS_ASSUME_NONNULL_END
