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

#import <EditorModel/DEInsertionModel.h>
#import <Model/DEIdentifier.h>
#import <Model/DEValueType.h>

@class DECanvasStateModel;
@class DEConnectionDraggingTarget;
@class DEPatchLibrary;
@class DEPortBindingModel;
@class DEPortModel;
@class DEValue;
@class DEPatchInstance;

/**
 You should check if the binding already exists before calling these methods. Most of the time you won't use them directly.
 Instead you should use the DEEditorConnectionManager:

 DEEditorCreateBindingIntent *intent = [DEEditorCreateBindingIntent intentWithLayerPort:port
                                                                                  patch:patch
                                                                              component:component
                                                                      portBindingsState:bindingsState
                                                                  currentInsertionModel:current
                                                                            canvasState:canvasState];

 if (intent.bindingAlreadyExists) {
  // No-op or do something with the existing binding
 } else {
  // Commit the intent
  current = [connectionManager createBindingWithIntent:intent
                                              position:position
                                          patchLibrary:patchLibrary];
 }

 */
@interface DEInsertionModel (BindingMutations)

// Adds a binding for a whole port (Opacity, Enabled, Position, Size)
// Will fail if a single component is already bound (e.g. Trying to bind entire Position when Position X is already bound)
// if connectBindingToPort and patch are set then the binding's input port will be connected
- (DEInsertionModel *)addBindingForLayerPort:(DEPortModel *)layerPort
                                  layerPatch:(DEPatchInstance *)layerPatch
                              insertionPoint:(CGPoint)insertionPoint
                                   portValue:(DEValue *)portValue
                                patchLibrary:(DEPatchLibrary *)patchLibrary
                                bindingModel:(DEPortBindingModel *)bindingModel
                        connectBindingToPort:(DEIdentifier)port
                                       patch:(DEIdentifier)patch
                                 canvasState:(DECanvasStateModel *)stateModel
                           focusBindingPatch:(BOOL)focusBindingPatch;

// Adds a new binding to a component of a vector port (Position X, Size Width, etc.)
// if connectBindingToPort and patch are set then the binding's input port will be connected
// The output will automatically be connected to the layer or a hidden vector patch or another combiner
- (DEInsertionModel *)addVecBindingForLayerPort:(DEPortModel *)layerPort
                                      component:(NSUInteger)component
                                     layerPatch:(DEPatchInstance *)layerPatch
                                 insertionPoint:(CGPoint)insertionPoint
                                 componentValue:(DEValue *)componentValue
                                      portValue:(DEValue *)portValue
                                   patchLibrary:(DEPatchLibrary *)patchLibrary
                                   bindingModel:(DEPortBindingModel *)bindingModel
                           connectBindingToPort:(DEIdentifier)port
                                          patch:(DEIdentifier)patch
                                    canvasState:(DECanvasStateModel *)stateModel
                              focusBindingPatch:(BOOL)focusBindingPatch;

- (DEInsertionModel *)replaceConnectionForPort:(DEIdentifier)portIdentifier
                                       onPatch:(DEIdentifier)patchIdentifier
                                     forTarget:(DEConnectionDraggingTarget *)target
                          previouslyBoundPatch:(DEPatchInstance *)bindingPatch
                       requestUserConfirmation:(BOOL)requestUserConfirmation;

@end
