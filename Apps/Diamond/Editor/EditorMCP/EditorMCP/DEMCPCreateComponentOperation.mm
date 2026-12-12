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

#import "DEMCPCreateComponentOperation.h"

#import <EditorLib/DEEditorConnectionManager.h>
#import <EditorLib/DEInsertionModel+LocalComponents.h>
#import <EditorLib/DEModelController.h>
#import <EditorLib/DEPortValuesManager.h>
#import <EditorMCP/DEMCPEditRun.h>
#import <EditorMCP/DEMCPSetOperation.h>
#import <EditorMCP/DEMCPUngroupLayersOperation.h>
#import <EditorModel/DEInsertionModel.h>
#import <Model/DECompactIdentifierRegistry.h>
#import <Model/DEComposition.h>
#import <Model/DELayer.h>
#import <Model/DELayerHierarchy.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPatchModel+Classifications.h>
#import <Model/DEPortBindingsState.h>
#import <Utils/DESafeAccess.h>
#import <Utils/NSArray+DAdditions.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DEMCPCreateComponentOperation

- (NSString *)name
{
  return @"createComponent";
}

- (nullable NSString *)applyOperation:(NSDictionary<NSString *, id> *)operation
                          inContainer:(DEPatchContainer *)container
                                  run:(DEMCPEditRun *)run
{
  if (!operation[@"ids"]) {
    return [self _createEmptyComponent:operation run:run];
  }
  if (operation[@"kind"] || operation[@"size"]) {
    return @"`kind` and `size` are for a new empty component, without `ids`; with `ids`, the component is made of those.";
  }
  NSArray *const references = DESafeArray(operation[@"ids"]);
  if (references.count == 0) {
    return @"createComponent's `ids` lists the patches and layers that go into the component; leave it out for an empty one.";
  }
  NSMutableOrderedSet<NSNumber *> *const members = [NSMutableOrderedSet orderedSet];
  NSMutableArray<DEPatchInstance *> *const layers = [NSMutableArray array];
  for (id reference in references) {
    DEMCPEditResult<DEPatchInstance *> *const patchResult = [run patchForReference:reference inContainer:container];
    DEPatchInstance *const patch = patchResult.value;
    if (!patch) {
      return patchResult.errorMessage;
    }
    if (patch.isComment) {
      return [NSString stringWithFormat:@"%@ is a comment: components hold patches and layers.", reference];
    }
    if (patch.isLayer) {
      [layers addObject:patch];
    }
    [members addObject:@(patch.identifier)];
  }
  DEModelController *const modelController = run.modelController;
  // Create Component groups the layers first, which measures what the canvas shows, except a single Group, which it keeps
  // as the component's top layer.
  const BOOL measuresLayers =
    layers.count > 1 || (layers.count == 1 && !layers.firstObject.isReusableComponentContainer);
  DERendererInspector *const canvasInspector = measuresLayers
    ? DEMCPCanvasInspector(@"createComponent",
                           [layers map:^id(DEPatchInstance *layer) {
                             return @(layer.identifier);
                           }],
                           container,
                           run)
    : nil;
  DEComposition *const composition = modelController.composition;
  NSString *const name = DESafeString(operation[@"name"])
  ?: [composition proposedComponentNameWithSelection:members.array onContainer:container.identifier]
    ?: @"New Component";
  DEPortBindingsState *const bindingsState =
    [DEPortBindingsState bindingsStateForCurrentContainer:container
                                             canvasStates:composition.canvasStates
                                         oldBindingsState:nil];
  DEEditorConnectionManager *const connectionManager =
    [[DEEditorConnectionManager alloc] initWithPortValuesManager:modelController.portValuesManager];
  NSString *const prototype = [DEComponent generateComponentPrototypeWithIdentifier:DEIdentifierCreate()];
  const DEDocumentComponentCreationResult result = [[run insertionModelForContainer:container]
    createDocumentComponentWithPatches:members.array
                                  name:name
                       uniquePrototype:prototype
                            portValues:modelController.portValuesManager.staticPortValues
                          patchLibrary:modelController.patchLibrary
                         bindingsState:bindingsState
                     connectionManager:connectionManager
                                device:modelController.device
                     rendererInspector:canvasInspector
                            mainLookup:modelController.mainLookup
                          patchLayouts:[modelController patchLayoutsForContainer:container]
              patchPrototypeNameLookup:modelController.prototypeNameLookup];
  DEInsertionModel *const insertionModel = result.insertionModel;
  DEPatchInstance *const instance = result.insertedInstance;
  if (!insertionModel || !instance || !result.main) {
    return @"Origami could not make a component of those.";
  }
  if (NSString *const failure = [run insert:[insertionModel insertionModelWithFocus:nil]]) {
    return failure;
  }
  if (NSString *const asName = DESafeString(operation[@"as"])) {
    [run setPatch:instance.identifier inContainer:container forName:asName];
    [run setComponentPrototype:prototype forName:asName];
  }
  return nil;
}

/// `{ "op": "createComponent", "kind": "layer" or "patch", "name", "size", "as" }` without `ids`.
- (nullable NSString *)_createEmptyComponent:(NSDictionary<NSString *, id> *)operation run:(DEMCPEditRun *)run
{
  NSString *const kind = DESafeString(operation[@"kind"]);
  const BOOL isLayer = [kind isEqualToString:@"layer"];
  if (!isLayer && ![kind isEqualToString:@"patch"]) {
    return @"createComponent without `ids` makes an empty component and needs `kind`: \"layer\" (its layers go in its top Group) or "
            "\"patch\".";
  }
  if (operation[@"size"] && !isLayer) {
    return @"`size` is the top Group's size, so only a layer component takes it.";
  }
  DEModelController *const modelController = run.modelController;
  DEComposition *const composition = modelController.composition;
  DEEditorConnectionManager *const connectionManager =
    [[DEEditorConnectionManager alloc] initWithPortValuesManager:modelController.portValuesManager];
  NSString *const prototype = [DEComponent generateComponentPrototypeWithIdentifier:DEIdentifierCreate()];
  const DEDocumentComponentCreationResult result = [[run insertionModelForContainer:composition.root]
    createEmptyDocumentComponentWithName:DESafeString(operation[@"name"]) ?: @"New Component"
                         uniquePrototype:prototype
                                 isLayer:isLayer
                            patchLibrary:modelController.patchLibrary
                       connectionManager:connectionManager
                           bindingsState:[DEPortBindingsState bindingsStateForCurrentContainer:composition.root
                                                                                  canvasStates:composition.canvasStates
                                                                              oldBindingsState:nil]
                patchPrototypeNameLookup:modelController.prototypeNameLookup];
  if (!result.main) {
    return @"Origami could not make the component.";
  }
  if (NSString *const failure = [run insert:[result.insertionModel insertionModelWithFocus:nil]]) {
    return failure;
  }
  DEComponent *const main = DESafeCastToClass([run containerNamed:prototype].value, DEComponent);
  const DEIdentifier groupID =
    isLayer ? main.layerHierarchy.root.sublayers.firstObject.identifier : DEIdentifierInvalid;
  NSString *const asName = DESafeString(operation[@"as"]);
  if (asName) {
    [run setComponentPrototype:prototype forName:asName];
    // Inside the component, `$<as>` is its top Group: `"parent": "$<as>"` puts layers in it.
    if (isLayer) {
      [run setPatch:groupID inContainer:main forName:asName];
    }
  }
  if (id const size = operation[@"size"]) {
    NSString *const groupReference =
      [[modelController compactIdentifierRegistryForContainer:main] compactStringForIdentifier:groupID];
    if (!main || !groupReference) {
      return @"the new component's Group is not there.";
    }
    return
      [[DEMCPSetOperation new] applyOperation:@{@"op" : @"set", @"id" : groupReference, @"inputs" : @ {@"Size" : size}}
                                  inContainer:main
                                          run:run];
  }
  return nil;
}

@end

NS_ASSUME_NONNULL_END
