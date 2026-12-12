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

#import "DEInsertionModel+ConnectionMutations.h"

#import <DEReportObjC/DEReportObjC.h>
#import <EditorLib/DEEditorFocus+Constructors.h>
#import <EditorLib/DEEditorFocus+Helpers.h>
#import <EditorLib/DEGraphComponentLayoutQueries.h>
#import <Log/DLog.h>
#import <Model/DEBuiltinInstance+Creation.h>
#import <Model/DECanvasStateModel.h>
#import <Model/DECommonPorts.h>
#import <Model/DEConnectionModel+Utils.h>
#import <Model/DELayerHierarchy.h>
#import <Model/DELayerPortModel.h>
#import <Model/DEPatchEditorData.h>
#import <Model/DEPatchModel+Classifications.h>
#import <Model/DEPatchModel+Mutations.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEPortBindingModel.h>
#import <Model/DEPortBindingsState.h>
#import <Model/DEPortEditorData.h>
#import <Model/DEPortModel.h>
#import <Model/DEValue.h>
#import <Utils/NSArray+DAdditions.h>

#import "DEInsertionModel+Mutations.h"
#import "DEPatchLibrary.h"
#import "DEStyle.h"

@implementation DEInsertionModel (ConnectionMutations)

- (instancetype)addConnectionToPort:(DEIdentifier)toPort fromPort:(DEIdentifier)fromPort
{
  DEIdentifier toPatch = [self findPatchForPort:toPort];
  DEIdentifier fromPatch = [self findPatchForPort:fromPort];

  DEConnectionModel *connection = [DEConnectionModel modelWithFromPortIdentifier:fromPort
                                                               ofPatchIdentifier:fromPatch
                                                                toPortIdentifier:toPort
                                                               ofPatchIdentifier:toPatch];

  return [self addConnection:connection];
}

- (instancetype)
  addConnectionsToLayerPorts:(NSArray<DPair<DEPortModel *, DEPatchInstance *> *> *)portPatchPairs
                   component:(NSUInteger)component
                 canvasState:(DECanvasStateModel *)canvasState
                      editor:(id<DEEditorControllerInterface>)editor
                    position:(CGPoint)position
               bindingsState:(DEPortBindingsState *)bindingsState
                patchLibrary:(DEPatchLibrary *)patchLibrary
          alreadyExistsBlock:(void (^)(DEInsertionModel *updatedIm, DEIdentifier bindingPatchId))alreadyExistsBlock
             newBindingBlock:
               (void (^)(DEInsertionModel *updatedIm, DEIdentifier bindingPatchId, DEPortModel *port))newBindingBlock
{
  DEInsertionModel *current = self;

  // We need to sort layerPorts by the order of the layers in the layer hierarchy.
  NSArray<NSNumber *> *const layerOrder = [current.patch.layerHierarchy
    layerIDsInOrder:[portPatchPairs map:^id _Nullable(DPair<DEPortModel *, DEPatchInstance *> *_Nonnull pair) {
      return @(pair.second.identifier);
    }]];
  portPatchPairs = [portPatchPairs
    sortedArrayUsingComparator:^NSComparisonResult(DPair<DEPortModel *, DEPatchInstance *> *_Nonnull pair1,
                                                   DPair<DEPortModel *, DEPatchInstance *> *_Nonnull pair2) {
      const auto idx1 = [layerOrder indexOfObject:@(pair1.second.identifier)];
      const auto idx2 = [layerOrder indexOfObject:@(pair2.second.identifier)];
      return idx1 < idx2 ? NSOrderedAscending : NSOrderedDescending;
    }];

  // Save the focus before iterating
  const DEIdentifier outputPortFocus = self.focus.selectedPort;
  const DEIdentifier outputPatchFocus = self.focus.selectedPatch;

  CGFloat yOffset = 0;
  for (DPair<DEPortModel *, DEPatchInstance *> *const pair in portPatchPairs) {
    DEPortModel *const port = pair.first;
    DEPatchInstance *const patch = pair.second;

    DEEditorCreateBindingIntent *intent = [DEEditorCreateBindingIntent intentWithLayerPort:port
                                                                                     patch:patch
                                                                                 component:component
                                                                         portBindingsState:bindingsState
                                                                     currentInsertionModel:current
                                                                               canvasState:canvasState];

    if (intent.bindingAlreadyExists) {
      if (alreadyExistsBlock) {
        alreadyExistsBlock(current, intent.bindingPatchIdentifier);
      }
    } else {
      /** Use the focus to determine the port & patch to connect.
       In the case of multiple ports in the portPatchGraph, later ports after the first may have no focus (e.g.
       when dragging a binding to the inspector view with multiple layers selected) -- in this case, we want to save
       the focused source patch. Overwrite the intent's connectToPort and connectToPatch so we do not rely on
       createBindingWithIntent's focus logic.
       */
      intent.connectToPort = outputPortFocus;
      intent.connectToPatch = outputPatchFocus;

      // Actually insert the binding
      CGPoint adjustedPosition = CGPointMake(position.x, position.y + yOffset);
      current = [editor.connectionManager createBindingWithIntent:intent
                                                         position:adjustedPosition
                                                     patchLibrary:patchLibrary];
      yOffset += 4.0;

      if (newBindingBlock) {
        newBindingBlock(current, current.focus.selectedPatches.lastObject.deIdentifierValue, port);
      }
    }
  }
  return current;
}

- (instancetype)addLogicPatchConnectionsForTarget:(DEConnectionDraggingTarget *)target
                                 withPrototypeKey:(NSString *)key
                                 currentContainer:(DEPatchContainer *)currentContainer
                                      draggedPort:(DEIdentifier)draggedPortIdentifier
                                     patchLibrary:(DEPatchLibrary *)patchLibrary
                                connectionManager:(DEEditorConnectionManager *)connectionManager
                                       mainLookup:(id<DEMainLookup>)mainLookup
{
  DELibraryInstance newInstance = [patchLibrary defaultNewInstanceForPrototype:key];
  DEInsertionModel *insertionModel = self;

  DEConnectionModel *existingConnection = [currentContainer findConnectionToInputPort:target.singleSelectionPort];
  DEReportMustFixIfNil(existingConnection, @"Connection missing from %@", target);

  DEPatchInstance *existingPatchInstance = [currentContainer findPatchWithIdentifier:existingConnection.fromPatch];
  newInstance.instance =
    [newInstance.instance modelWithPosition:CGPointMake(existingPatchInstance.editorData.position.x,
                                                        existingPatchInstance.editorData.position.y)];

  // Remove existing connection from current insertion model
  DEConnectionModel *connectionToRemove = [DEConnectionModel modelWithFromPortIdentifier:existingConnection.fromPort
                                                                       ofPatchIdentifier:existingConnection.fromPatch
                                                                        toPortIdentifier:target.singleSelectionPort
                                                                       ofPatchIdentifier:target.patch];
  if (connectionToRemove) {
    insertionModel = [connectionManager removeConnections:@[ connectionToRemove ] currentInsertionModel:insertionModel];
  }

  // Build new insertion model with patch
  DEPortModel *orPatchFirstInput = newInstance.instance.inputs[0];
  DEPortModel *orPatchSecondInput = newInstance.instance.inputs[1];
  DEPortModel *orPatchOutput = newInstance.instance.outputs[0];

  insertionModel = [insertionModel insertInstanceFromLibrary:newInstance mainLookup:mainLookup];
  insertionModel = [insertionModel addConnectionToPort:orPatchFirstInput.identifier
                                              fromPort:existingConnection.fromPort];
  insertionModel = [insertionModel addConnectionToPort:orPatchSecondInput.identifier fromPort:draggedPortIdentifier];
  insertionModel = [insertionModel addConnectionToPort:target.singleSelectionPort fromPort:orPatchOutput.identifier];

  // Update focus to refer to the target port (for appropriate insertion point)
  DEEditorFocus *focus = [DEEditorFocus graphPort:target.singleSelectionPort onPatch:target.patch isInput:YES];
  insertionModel = [insertionModel insertionModelWithFocus:focus];

  // Add new insertion model
  return insertionModel;
}

#pragma mark - Helpers

- (DEIdentifier)findPatchForPort:(DEIdentifier)port
{
  __block DEIdentifier patch = DEIdentifierInvalid;
  [self.patch findPortIdentifier:port
                       withBlock:^(DEPortModel *portModel, DEPatchInstance *parent, BOOL isInput, NSUInteger idx) {
                         patch = parent.identifier;
                       }];
  return patch;
}

@end
