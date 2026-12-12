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

#import "DEMCPCommentOperation.h"

#import <EditorLib/DEContainerPatchLayouts.h>
#import <EditorLib/DEInsertionModel+Comments.h>
#import <EditorLib/DEInsertionModel+Mutations.h>
#import <EditorLib/DEModelController.h>
#import <EditorLib/DEPatchViewLayout.h>
#import <EditorMCP/DEMCPEditRun.h>
#import <EditorMCP/DEMCPValueDecoder.h>
#import <EditorModel/DEInsertionModel.h>
#import <Model/DECommonPorts.h>
#import <Model/DEPatchEditorData.h>
#import <Model/DEPatchGraph.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPatchModel+Classifications.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEPortModel.h>
#import <Utils/DESafeAccess.h>
#import <Utils/NSArray+DAdditions.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DEMCPCommentOperation

- (NSString *)name
{
  return @"comment";
}

- (nullable NSString *)applyOperation:(NSDictionary<NSString *, id> *)operation
                          inContainer:(DEPatchContainer *)container
                                  run:(DEMCPEditRun *)run
{
  NSArray *const references = DESafeArray(operation[@"contains"]);
  if (references.count == 0) {
    return @"comment needs `contains`: the patches (and comments) it goes around.";
  }
  DEModelController *const modelController = run.modelController;
  DIdentifierDictionary<DEPatchViewLayout *> *const layouts = [modelController patchLayoutsForContainer:container];
  CGRect frame = CGRectNull;
  for (id reference in references) {
    DEMCPEditResult<DEPatchInstance *> *const patchResult = [run patchForReference:reference inContainer:container];
    DEPatchInstance *const patch = patchResult.value;
    if (!patch) {
      return patchResult.errorMessage;
    }
    if (![DEContainerPatchLayouts isPatchShownInPatchEditor:patch]) {
      return [NSString
        stringWithFormat:@"%@ is not in the patch graph (a layer or a hidden patch): comments go around patches.",
                         reference];
    }
    if (patch.editorData.needsAutoLayout) {
      return [NSString
        stringWithFormat:@"%@ has no place in the patch graph yet: Origami places new patches when the patch editor "
                          "shows their container. Call show for this container, then add the comment in a later call.",
                         reference];
    }
    DEPatchViewLayout *const layout = layouts[patch.identifier];
    if (!layout) {
      return [NSString stringWithFormat:@"%@ has no frame in the patch graph.", reference];
    }
    frame = CGRectUnion(frame, layout.frame);
  }
  DEInsertionModel *insertionModel =
    [[run insertionModelForContainer:container] insertCommentAroundGraphRect:frame
                                                                       title:DESafeString(operation[@"title"])
                                                                patchLibrary:modelController.patchLibrary
                                                                  mainLookup:modelController.mainLookup];
  DEPatchInstance *const comment = [insertionModel.patch.patchGraph.patches
    de_firstObjectPassingTest:^BOOL(DEPatchInstance *patch, NSUInteger idx, BOOL *stop) {
      return patch.isComment && [container.patchGraph findPatchWithIdentifier:patch.identifier] == nil;
    }];
  if (!comment) {
    return @"Origami could not add the comment.";
  }
  if (id const color = operation[@"color"]) {
    DEPortModel *const colorPort = [comment findInputPortWithTag:DECommentPortTagColor];
    DEMCPEditResult<DEValue *> *const value = colorPort
      ? [[[DEMCPValueDecoder alloc] initWithContainer:container modelController:modelController
                                        resourceNames:@{}] valueForJSON:color
                                                                   port:colorPort
                                                           currentValue:colorPort.defaultValue]
      : nil;
    DEValue *const colorValue = value.value;
    if (!colorPort || !colorValue) {
      return [@"color: " stringByAppendingString:value.errorMessage ?: @"comments here take no color."];
    }
    insertionModel = [insertionModel addValues:@{@(colorPort.identifier) : colorValue}];
  }
  if (NSString *const failure = [run insert:[insertionModel insertionModelWithFocus:nil]]) {
    return failure;
  }
  if (NSString *const name = DESafeString(operation[@"as"])) {
    [run setPatch:comment.identifier inContainer:container forName:name];
  }
  return nil;
}

@end

NS_ASSUME_NONNULL_END
