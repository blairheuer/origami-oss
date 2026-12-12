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

#import "DEMCPGroupLayersOperation.h"

#import <EditorLib/DEInsertionModel+LayerGroupingMutations.h>
#import <EditorLib/DEModelController.h>
#import <EditorLib/DEPortValuesManager.h>
#import <EditorLib/DERendererInspector+Utils.h>
#import <EditorMCP/DEMCPEditRun.h>
#import <EditorMCP/DEMCPLayerPlacement.h>
#import <EditorMCP/DEMCPUngroupLayersOperation.h>
#import <EditorModel/DEInsertionModel.h>
#import <Model/DEComposition.h>
#import <Model/DEPatchGraph.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPatchModel+Classifications.h>
#import <Model/DEPatchModel+Mutations.h>
#import <Model/DEPortBindingsState.h>
#import <Utils/DESafeAccess.h>
#import <Utils/NSArray+DAdditions.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DEMCPGroupLayersOperation

- (NSString *)name
{
  return @"groupLayers";
}

- (nullable NSString *)applyOperation:(NSDictionary<NSString *, id> *)operation
                          inContainer:(DEPatchContainer *)container
                                  run:(DEMCPEditRun *)run
{
  DEMCPEditResult<NSArray<NSNumber *> *> *const layersResult =
    [DEMCPLayerPlacement layersForReferences:operation[@"ids"] inContainer:container run:run];
  NSArray<NSNumber *> *const layers = layersResult.value;
  if (!layers) {
    return [@"groupLayers `ids` " stringByAppendingString:layersResult.errorMessage ?: @""];
  }
  NSString *const fit = DESafeString(operation[@"fit"]) ?: @"selection";
  if (![fit isEqualToString:@"selection"] && ![fit isEqualToString:@"parent"]) {
    return @"`fit` is \"selection\" (the group's frame fits the layers, as ⌘G does) or \"parent\" (it fills their parent).";
  }
  const BOOL layout = DESafeNumber(operation[@"layout"]).boolValue;
  if (layout && [fit isEqualToString:@"parent"]) {
    return @"Group with Layout fits the selection: leave out `fit` with `layout`.";
  }
  DERendererInspector *const canvasInspector = DEMCPCanvasInspector(@"groupLayers", layers, container, run);
  DEModelController *const modelController = run.modelController;
  DEPortBindingsState *const bindingsState =
    [DEPortBindingsState bindingsStateForCurrentContainer:container
                                             canvasStates:modelController.composition.canvasStates
                                         oldBindingsState:nil];
  DEInsertionModel *insertionModel =
    [[run insertionModelForContainer:container] groupLayers:layers
                                                     device:modelController.device
                                               patchLibrary:modelController.patchLibrary
                                            graphPortValues:modelController.portValuesManager.portValues
                                              bindingsState:bindingsState
                                          rendererInspector:canvasInspector
                                             fitToContainer:[fit isEqualToString:@"parent"]
                                          skipRepositioning:NO
                                               enableLayout:layout
                                                 mainLookup:modelController.mainLookup];
  DEPatchInstance *const group = [insertionModel.patch.patchGraph.patches
    de_firstObjectPassingTest:^BOOL(DEPatchInstance *patch, NSUInteger idx, BOOL *stop) {
      return patch.isLayer && [container.patchGraph findPatchWithIdentifier:patch.identifier] == nil;
    }];
  if (!insertionModel || !group) {
    return @"Origami could not group those layers.";
  }
  if (NSString *const name = DESafeString(operation[@"name"])) {
    insertionModel =
      [insertionModel insertionModelWithPatch:[insertionModel.patch modelWithUpdate:[group modelByChangingName:name]]];
  }
  if (NSString *const failure = [run insert:[insertionModel insertionModelWithFocus:nil]]) {
    return failure;
  }
  if (NSString *const name = DESafeString(operation[@"as"])) {
    [run setPatch:group.identifier inContainer:container forName:name];
  }
  return nil;
}

@end

NS_ASSUME_NONNULL_END
