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

#import "DEMCPSetSourceOperation.h"

#import <ComponentInfoLib/DESKSLCompiler.h>
#import <ComponentInfoLib/DESKSLShaderPatchEditor.h>
#import <EditorLib/DEJavaScriptSourceChange.h>
#import <EditorLib/DEModelController+JavaScriptSource.h>
#import <EditorMCP/DEMCPEditRun.h>
#import <Model/DECommonPatches.h>
#import <Model/DEPatchModel.h>
#import <Utils/DESafeAccess.h>
#import <Utils/NSArray+DAdditions.h>

NS_ASSUME_NONNULL_BEGIN

static NSString *_compilationErrors(DESKSLCompilationResult *compilation)
{
  NSArray<NSString *> *const lines = [compilation.errors map:^id(DESKSLCompilationError *error) {
    return [NSString stringWithFormat:@"line %ld: %@", static_cast<long>(error.line), error.message];
  }];
  return lines.count > 0 ? [lines componentsJoinedByString:@"; "] : @"it did not compile.";
}

@implementation DEMCPSetSourceOperation

- (NSString *)name
{
  return @"setSource";
}

- (nullable NSString *)applyOperation:(NSDictionary<NSString *, id> *)operation
                          inContainer:(DEPatchContainer *)container
                                  run:(DEMCPEditRun *)run
{
  NSString *const source = DESafeString(operation[@"source"]);
  if (!source) {
    return @"setSource needs `source`, the whole script or shader.";
  }
  DEMCPEditResult<DEPatchInstance *> *const result = [run patchForReference:operation[@"id"] ?: @""
                                                                inContainer:container];
  DEPatchInstance *const patch = result.value;
  if (!patch) {
    return result.errorMessage;
  }
  return [[self class] setSource:source ofPatch:patch inContainer:container run:run];
}

+ (nullable NSString *)setSource:(NSString *)source
                         ofPatch:(DEPatchInstance *)patch
                     inContainer:(DEPatchContainer *)container
                             run:(DEMCPEditRun *)run
{
  if ([patch.prototype isEqualToString:DEPatchPrototypeJavascript]) {
    // Every patch sharing the script takes the new one, so each can report what it logs.
    [run.modelController
      enumerateJavaScriptPatchesSharingScriptOfPatch:patch
                                               block:^(DEPatchContainer *sharingContainer, DEPatchInstance *instance) {
                                                 [run noteChangedSourceOfPatch:instance.identifier
                                                                   inContainer:sharingContainer];
                                               }];
    DEJavaScriptSourceChange *const change = [run.modelController changeSettingJavaScriptSource:source ofPatch:patch];
    DEInsertionModel *const insertionModel = change.insertionModel;
    return insertionModel ? [run insert:insertionModel]
                          : [NSString stringWithFormat:@"The script cannot be used: %@", change.errorMessage];
  }

  if ([patch.prototype isEqualToString:DEPatchPrototypeShaderLayer]) {
    DESKSLCompilationResult *const compilation = [DESKSLCompiler compileSource:source];
    if (!compilation.success) {
      return [NSString stringWithFormat:@"The shader does not compile: %@", _compilationErrors(compilation)];
    }
    DEInsertionModel *const insertionModel =
      [DESKSLShaderPatchEditor insertionModel:[run insertionModelForContainer:container]
                              byStoringSource:source
                                  compilation:compilation
                                     forPatch:patch];
    if (!insertionModel) {
      return @"This Shader layer has no shader source input.";
    }
    [run noteChangedSourceOfPatch:patch.identifier inContainer:container];
    return [run insert:insertionModel];
  }

  return [NSString stringWithFormat:@"%@ is %@: setSource works on JavaScript patches and Shader layers.",
                                    patch.name ?: @"That patch",
                                    patch.prototype];
}

@end

NS_ASSUME_NONNULL_END
