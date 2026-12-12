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

#import "DEMCPSetTypeOperation.h"

#import <EditorLib/DEInsertionModel+Mutations.h>
#import <EditorLib/DEModelController.h>
#import <EditorLib/DEPatchLibrary.h>
#import <EditorLib/DEPatchTypeVarianceManager.h>
#import <EditorLib/DEPortValuesManager.h>
#import <EditorMCP/DEMCPEditRun.h>
#import <EditorMCP/DEMCPValueEncoder.h>
#import <EditorModel/DEInsertionModel.h>
#import <Model/DEPatchInstance+TypeVariance.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPatchModel+Classifications.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DETypeInfo.h>
#import <Model/DEValueType.h>
#import <Utils/DESafeAccess.h>
#import <Utils/NSArray+DAdditions.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DEMCPSetTypeOperation

- (NSString *)name
{
  return @"setType";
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
  NSString *const name = DESafeString(operation[@"type"]);
  DEModelController *const modelController = run.modelController;
  DEPatchLibrary *const library = modelController.patchLibrary;
  // What the patch editor's Change Type menu offers, JavaScript patches' types from their scripts included.
  DEPatchTypeVarianceManager *const typeVariance = modelController.typeVarianceManager;
  if (![typeVariance canChangeTypeOfPatch:patch]) {
    return [NSString stringWithFormat:@"%@'s type cannot change.", patch.name ?: patch.prototype];
  }
  NSArray<DETypeInfo *> *const types = [typeVariance supportedTypesForPatch:patch];
  NSArray<NSString *> *const names = [[NSOrderedSet orderedSetWithArray:[types map:^id _Nullable(DETypeInfo *typeInfo) {
                                                      return DEMCPTypeName(typeInfo);
                                                    }]] array];
  DETypeInfo *const typeInfo = name
    ? [types de_firstObjectPassingTest:^BOOL(DETypeInfo *candidate, NSUInteger idx, BOOL *stop) {
        return [DEMCPTypeName(candidate) isEqualToString:name];
      }]
    : nil;
  if (!typeInfo) {
    return [NSString
      stringWithFormat:@"`type` is one of %@ (describe's `variableTypes`).", [names componentsJoinedByString:@", "]];
  }
  if (patch.typeVariant == typeInfo.type && DEValueSubtypesAreEqual(patch.subtypeVariant, typeInfo.subtype)) {
    return nil;
  }
  if (patch.isGlobalWirelessBroadcaster && [container globalBroadcasterHasOutgoingConnectionInContainer:patch]) {
    return @"this global broadcaster has receivers, and changing its type asks the user whether to update or disconnect "
           @"them: change it in the editor.";
  }
  DEInsertionModel *const insertionModel = [run insertionModelForContainer:container];
  DEInsertionModel *const changed = [insertionModel changeTypeInfo:typeInfo
                                                          forPatch:patch.identifier
                                                      patchLibrary:library
                                                        portValues:modelController.portValuesManager.portValues
                                                   resourceManager:modelController.resourceManager];
  if (changed.patch == insertionModel.patch) {
    return patch.isJavaScript
      ? @"Origami could not rebuild the JavaScript patch's ports for that type: check its script with read_source."
      : @"Origami could not change its type.";
  }
  return [run insert:changed];
}

@end

NS_ASSUME_NONNULL_END
