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

#import "DEPatchModel+UnsafeMutations.h"

#import <Model/DEConnectionModel.h>
#import <Model/DELayer+Mutations.h>
#import <Model/DELayerHierarchy.h>
#import <Model/DEPatchEditorData+Mutations.h>
#import <Model/DEPatchGraph.h>
#import <Model/DEPatchModel+Mutations.h>
#import <Model/DEPortModel+Mutations.h>
#import <Utils/NSArray+DAdditions.h>

@implementation DEPatchInstance (UnsafeMutations)

- (DEPatchInstance *)unsafe_modelByChangingIdentifier:(DEIdentifier)identifier
{
  DEPatchInstance *newRoot = [[[self class] alloc] initWithIdentifier:identifier
                                                              builtin:self.builtin
                                                            prototype:self.prototype
                                                   componentReference:self.componentReference
                                                                 type:self.type
                                                                 name:self.name
                                                               inputs:self.inputs
                                                              outputs:self.outputs
                                                           patchGraph:nil
                                                       layerHierarchy:nil
                                                           editorData:self.editorData
                                                  replaceableBuiltins:nil
                                                     isPatchEphemeral:self.isPatchEphemeral];
  return newRoot;
}

- (DEPatchInstance *)unsafe_modelReusingIdentifiersFromPatch:(DEPatchInstance *)other
{
  DEPatchInstance *newPatch = [self unsafe_modelByChangingIdentifier:other.identifier];
  newPatch = [newPatch modelByApplyingEditorData:other.editorData];

  NSArray<DEPortModel *> * (^updatePorts)(NSArray<DEPortModel *> *newPorts, NSArray<DEPortModel *> *oldPorts) =
    ^NSArray<DEPortModel *> *(NSArray<DEPortModel *> *newPorts, NSArray<DEPortModel *> *oldPorts)
  {
    return [newPorts mapObjects:^id(DEPortModel *newPort, NSUInteger idx, BOOL *stop) {
      if (oldPorts.count > idx) {
        DEPortModel *oldPort = oldPorts[idx];
        return [newPort modelWithIdentifier:oldPort.identifier];
      }
      // If there are no more ports to match from the old patch, leave them unchanged.
      return newPort;
    }];
  };

  newPatch = [newPatch modelWithInputs:updatePorts(self.inputs, other.inputs)];
  newPatch = [newPatch modelWithOutputs:updatePorts(self.outputs, other.outputs)];

  return newPatch;
}

@end

@implementation DEPatchContainer (UnsafeMutations)

- (DEPatchContainer *)_unsafe_modelByChangingIdentifier:(DEIdentifier)identifier
{
  DEPatchContainer *newRoot = [[[self class] alloc] initWithIdentifier:identifier
                                                               builtin:self.builtin
                                                             prototype:self.prototype
                                                    componentReference:self.componentReference
                                                                  type:self.type
                                                                  name:self.name
                                                                inputs:self.inputs
                                                               outputs:self.outputs
                                                            patchGraph:self.patchGraph
                                                        layerHierarchy:self.layerHierarchy
                                                            editorData:self.editorData
                                                   replaceableBuiltins:self.replaceableBuiltins
                                                      isPatchEphemeral:self.isPatchEphemeral];
  return (DEPatchContainer *)newRoot;
}

- (instancetype)_unsafe_modelReusingIdentifiersAndConnectionsFromPatch:(DEPatchContainer *)other
{
  DEPatchContainer *newPatch = [self _unsafe_modelByChangingIdentifier:other.identifier];
  DELayer *newRoot = [newPatch.layerHierarchy.root modelWithIdentifier:other.identifier];
  newPatch = [newPatch modelByUpdatingLayerHierarchyRoot:newRoot];
  newPatch = [newPatch modelByApplyingEditorData:other.editorData];

  NSArray<DEConnectionModel *> *newConnections = [newPatch.patchGraph.connections
    mapObjects:^id _Nullable(DEConnectionModel *_Nonnull obj, NSUInteger idx, BOOL *_Nonnull stop) {
      if (obj.fromPatch == self.identifier) {
        return [[DEConnectionModel alloc] initWithFromPort:obj.fromPort
                                                 fromPatch:other.identifier
                                                    toPort:obj.toPort
                                                   toPatch:obj.toPatch];
      } else if (obj.toPatch == self.identifier) {
        return [[DEConnectionModel alloc] initWithFromPort:obj.fromPort
                                                 fromPatch:obj.fromPatch
                                                    toPort:obj.toPort
                                                   toPatch:other.identifier];
      }
      return obj;
    }];

  newPatch = [newPatch modelWithConnections:newConnections];
  return newPatch;
}

@end

@implementation DEComponent (Mutations)

- (instancetype)unsafe_componentByConformingToComponent:(DEComponent *)replacement
{
  DEComponent *toBeUpdated = self;

  DEPatchEditorData *updatedEditorData = toBeUpdated.editorData;
  updatedEditorData = [updatedEditorData withUnlinkedCleared];
  toBeUpdated = [toBeUpdated modelByApplyingEditorData:updatedEditorData];

  toBeUpdated = [toBeUpdated modelByChangingPrototype:replacement.prototype];
  toBeUpdated = [toBeUpdated _unsafe_modelReusingIdentifiersAndConnectionsFromPatch:replacement];
  return toBeUpdated;
}

@end
