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

#import <EditorLib/DEEditorControllerInterface.h>
#import <EditorModel/DEInsertionModel.h>

@class DECanvasStateModel;
@class DEPatchLibrary;
@class DEPortBindingsState;
@class DEPortModel;

@protocol DEMainLookup;

// Abstracts the logic of adding connections + bindings if needed
@interface DEInsertionModel (ConnectionMutations)

// Main entry point for making a simple connection between patches
- (instancetype)addConnectionToPort:(DEIdentifier)toPort fromPort:(DEIdentifier)fromPort;

/**
 Helper Fn to connect bindings to multiple selected patches.

 @param portPatchPairs This is an array of pairs of ports and owning patch so we can create the right connections
 @param component The component to bind, or NSNotFound for whole port
 @param canvasState The current canvas state
 @param editor The editor interface, which we need to create the bindings
 @param position Where the binding should be positioned
 @param bindingsState The current bindings state
 @param patchLibrary The current container library so we can look up binding patches
 @param alreadyExistsBlock This block will be called once for each binding that already exists
 @param newBindingBlock This block will be called once for each new binding
 @return An insertion model with the added bindings
 */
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
               (void (^)(DEInsertionModel *updatedIm, DEIdentifier bindingPatchId, DEPortModel *port))newBindingBlock;

- (instancetype)addLogicPatchConnectionsForTarget:(DEConnectionDraggingTarget *)target
                                 withPrototypeKey:(NSString *)key
                                 currentContainer:(DEPatchContainer *)currentContainer
                                      draggedPort:(DEIdentifier)draggedPortIdentifier
                                     patchLibrary:(DEPatchLibrary *)patchLibrary
                                connectionManager:(DEEditorConnectionManager *)connectionManager
                                       mainLookup:(id<DEMainLookup>)mainLookup;

@end
