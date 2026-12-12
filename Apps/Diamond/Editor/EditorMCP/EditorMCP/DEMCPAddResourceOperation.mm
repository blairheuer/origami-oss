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

#import "DEMCPAddResourceOperation.h"

#import <EditorLib/DEInsertionModel+Resources.h>
#import <EditorLib/DEModelController.h>
#import <EditorMCP/DEMCPEditRun.h>
#import <EditorMCP/DEMCPLayerPlacement.h>
#import <EditorModel/DEInsertionModel.h>
#import <Model/DELayer.h>
#import <Model/DELayerHierarchy.h>
#import <Model/DEMutationSource.h>
#import <Model/DEPatchGraph.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPatchModel+Mutations.h>
#import <Model/DEResourceInfo.h>
#import <Utils/DESafeAccess.h>
#import <Utils/NSArray+DAdditions.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DEMCPAddResourceOperation

+ (NSDictionary<NSNumber *, NSString *> *)pathsInOperations:(NSArray<id> *)operations
{
  NSMutableDictionary<NSNumber *, NSString *> *const paths = [NSMutableDictionary dictionary];
  [operations enumerateObjectsUsingBlock:^(id operation, NSUInteger index, BOOL *stop) {
    NSDictionary<NSString *, id> *const dictionary = DESafeDictionary(operation);
    NSString *const path = DESafeString(dictionary[@"path"]);
    if ([DESafeString(dictionary[@"op"]) isEqualToString:@"addResource"] && path.length > 0) {
      paths[@(index)] = path;
    }
  }];
  return paths;
}

- (NSString *)name
{
  return @"addResource";
}

- (nullable NSString *)applyOperation:(NSDictionary<NSString *, id> *)operation
                          inContainer:(DEPatchContainer *)container
                                  run:(DEMCPEditRun *)run
{
  NSString *const path = DESafeString(operation[@"path"]);
  if (path.length == 0) {
    return @"addResource needs `path`: a file on this Mac.";
  }
  NSString *const name = DESafeString(operation[@"as"]);
  const BOOL addsLayer = operation[@"parent"] != nil || operation[@"index"] != nil;
  if (!name && !addsLayer) {
    return @"addResource needs `as`, so later operations can use it as { \"resource\": \"$<as>\" }, or `parent` and `index` "
           @"to add a layer that shows it.";
  }
  DEResourceInfo *const resource = run.resolvedResources[path];
  DEValue *const value = resource ? run.resolvedResourceValues[@(resource.opaque)] : nil;
  if (!resource || !value) {
    return [NSString stringWithFormat:@"Origami could not read %@.", path];
  }
  if (name) {
    [run setResource:resource forName:name];
  }
  if (!addsLayer) {
    return nil;
  }

  DEMCPEditResult<DEMCPLayerPlacement *> *const placementResult = [DEMCPLayerPlacement placementForOperation:operation
                                                                                                 inContainer:container
                                                                                                         run:run];
  DEMCPLayerPlacement *const placement = placementResult.value;
  if (!placement) {
    return placementResult.errorMessage;
  }
  DELayer *const parent =
    placement.isTopLevel ? container.layerHierarchy.root : [container.layerHierarchy find:placement.parent];
  if (!parent) {
    return @"the parent is not in the layer list.";
  }
  if (NSString *const problem = [placement problemWithChildCount:parent.sublayers.count]) {
    return problem;
  }
  DEModelController *const modelController = run.modelController;
  DEInsertionModel *insertionModel =
    [[run insertionModelForContainer:container] addLayerWithResourceInfo:resource
                                                                   value:value
                                                                position:CGPointZero
                                                            patchLibrary:modelController.patchLibrary
                                                             parentLayer:parent
                                                                 atIndex:placement.index
                                                          mutationSource:DEMutationSourceCanvasDrawing
                                                              mainLookup:modelController.mainLookup];
  DEPatchInstance *const layer = [insertionModel.patch.patchGraph.patches
    de_firstObjectPassingTest:^BOOL(DEPatchInstance *patch, NSUInteger idx, BOOL *stop) {
      return [container.patchGraph findPatchWithIdentifier:patch.identifier] == nil;
    }];
  if (!layer) {
    return
      [NSString stringWithFormat:
                  @R"(no layer shows this kind of file (%@): use it on an input instead, { "resource": "$<as>" }.)",
                  path.pathExtension.length > 0 ? path.pathExtension : path.lastPathComponent];
  }
  if (NSString *const layerName = DESafeString(operation[@"name"])) {
    insertionModel = [insertionModel
      insertionModelWithPatch:[insertionModel.patch modelWithUpdate:[layer modelByChangingName:layerName]]];
  }
  if (NSString *const failure = [run insert:[insertionModel insertionModelWithFocus:nil]]) {
    return failure;
  }
  if (name) {
    [run setPatch:layer.identifier inContainer:container forName:name];
  }
  return nil;
}

@end

NS_ASSUME_NONNULL_END
