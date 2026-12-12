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

#import "DEMCPDeleteComponentOperation.h"

#import <EditorLib/DEEditor.h>
#import <EditorLib/DEEditorFocus+Constructors.h>
#import <EditorLib/DEModelController.h>
#import <EditorMCP/DEMCPEditRun.h>
#import <EditorModel/DEInsertionModel.h>
#import <EditorRemodel/DEEditorFocus.h>
#import <Model/DEComposition.h>
#import <Model/DEPatchGraph.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPatchModel+Classifications.h>
#import <Utils/DESafeAccess.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DEMCPDeleteComponentOperation

- (NSString *)name
{
  return @"deleteComponent";
}

- (nullable NSString *)applyOperation:(NSDictionary<NSString *, id> *)operation
                          inContainer:(DEPatchContainer *)container
                                  run:(DEMCPEditRun *)run
{
  NSString *const reference = DESafeString(operation[@"component"]);
  if (reference.length == 0) {
    return @"deleteComponent needs `component`: a document component's prototype, as list_components shows it.";
  }
  DEMCPEditResult<DEPatchContainer *> *const mainResult = [run containerNamed:reference];
  DEComponent *const main = DESafeCastToClass(mainResult.value, DEComponent);
  if (!main) {
    return mainResult.errorMessage ?: [NSString stringWithFormat:@"%@ is not a document component.", reference];
  }
  DEComposition *const composition = run.modelController.composition;
  const NSUInteger instances =
    [composition countInstancesOfMainComponents:[NSSet setWithObject:main]][main.prototype].unsignedIntegerValue;
  if (instances > 0 && !DESafeNumber(operation[@"ungroupInstances"]).boolValue) {
    return [NSString
      stringWithFormat:@"%@ has %lu instance%@, which deleting it turns into their contents (Delete asks the user to "
                        "confirm this): pass \"ungroupInstances\": true to do it.",
                       main.name ?: reference,
                       static_cast<unsigned long>(instances),
                       instances == 1 ? @"" : @"s"];
  }
  // As Delete on a main: a Virtual Sublayer's own main goes with it.
  NSMutableSet<NSString *> *const prototypes = [NSMutableSet setWithObject:main.prototype];
  for (DEPatchInstance *patch in main.patchGraph.patches) {
    if (patch.isVirtualLayer) {
      [prototypes addObject:patch.prototype];
    }
  }
  // The user's selection stays, unless the editor shows the component being deleted.
  DEEditor *const editor = run.modelController.editor;
  DEEditorFocus *const focus =
    editor.currentContainer.identifier == main.identifier || !editor.focus ? [DEEditorFocus layers] : editor.focus;
  return [run insert:[[run insertionModelForContainer:composition.root] insertionModelWithDeletedComponents:prototypes
                                                                                                      focus:focus]];
}

@end

NS_ASSUME_NONNULL_END
