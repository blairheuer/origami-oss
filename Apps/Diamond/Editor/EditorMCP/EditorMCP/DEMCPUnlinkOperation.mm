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

#import "DEMCPUnlinkOperation.h"

#import <EditorLib/DEInsertionModel+Unlinking.h>
#import <EditorLib/DEInsertionModelMainLookup.h>
#import <EditorLib/DEModelController.h>
#import <EditorLib/DEPatchLibrary.h>
#import <EditorLib/DEPortValuesManager.h>
#import <EditorMCP/DEMCPEditRun.h>
#import <EditorModel/DEInsertionModel.h>
#import <Model/DEComponentUnlinkInfo.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPatchModel+Classifications.h>
#import <Model/DEPatchModel+Search.h>
#import <Utils/DESafeAccess.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DEMCPUnlinkOperation

- (NSString *)name
{
  return @"unlink";
}

- (nullable NSString *)applyOperation:(NSDictionary<NSString *, id> *)operation
                          inContainer:(DEPatchContainer *)container
                                  run:(DEMCPEditRun *)run
{
  DEMCPEditResult<DEPatchInstance *> *const patchResult = [run patchForReference:operation[@"id"] ?: [NSNull null]
                                                                     inContainer:container];
  DEComponentInstance *const instance = DESafeCastToClass(patchResult.value, DEComponentInstance);
  if (!instance) {
    return patchResult.errorMessage ?: [NSString stringWithFormat:@"%@ is not a component instance.", operation[@"id"]];
  }
  DEModelController *const modelController = run.modelController;
  if (!instance.isComponent || ![modelController.patchLibrary canUnlinkPatch:instance]) {
    return [NSString
      stringWithFormat:@"%@ (%@) cannot be unlinked: only component instances can, and not Virtual Sublayers.",
                       operation[@"id"],
                       instance.name ?: instance.prototype];
  }
  NSString *const name = DESafeString(operation[@"name"]) ?: instance.name ?: @"";
  DEInsertionModel *const insertionModel = [run insertionModelForContainer:container];
  DEInsertionModelMainLookup *const mainLookup =
    [[DEInsertionModelMainLookup alloc] initWithModelController:modelController];
  mainLookup.insertionModel = insertionModel;
  NSArray<DEPatchInstance *> *unlinkedPatches = nil;
  DEInsertionModel *const unlinked = [insertionModel
     unlinkComponents:@[ [[DEComponentUnlinkInfo alloc] initWithInstance:instance containerToUnlinkIn:container] ]
            usingName:name
           mainLookup:mainLookup
    staticValueReader:modelController.portValuesManager
      modelController:modelController
      unlinkedPatches:&unlinkedPatches];
  if (unlinkedPatches.count == 0) {
    return [NSString stringWithFormat:@"Origami could not unlink %@.", operation[@"id"]];
  }
  if (NSString *const failure = [run insert:[unlinked insertionModelWithFocus:nil]]) {
    return failure;
  }
  if (NSString *const asName = DESafeString(operation[@"as"])) {
    DEPatchContainer *const now = [run containerNamed:container.isRoot ? @"root" : container.prototype].value;
    DEPatchInstance *const updated = [now findPatchWithIdentifier:instance.identifier];
    [run setPatch:instance.identifier inContainer:container forName:asName];
    if (updated.prototype) {
      [run setComponentPrototype:updated.prototype forName:asName];
    }
  }
  return nil;
}

@end

NS_ASSUME_NONNULL_END
