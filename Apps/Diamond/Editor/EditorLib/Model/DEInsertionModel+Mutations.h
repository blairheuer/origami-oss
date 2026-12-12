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
#import <Model/DELibraryInstance.h>
#import <Model/DEMutationSource.h>
#import <Model/DEPatchEditorData.h>
#import <Model/DEValueType.h>
#import <Model/NSNumber+DEIdentifier.h>

@class DECanvasStateModel;
@class DEComponentAndValues;
@class DEComposition;
@class DEConnectionModel;
@class DEEditorConnectionManager;
@class DEEditorFocus;
@class DEInsertionModel;
@class DELayer;
@class DEModelController;
@class DEPatchEditorData;
@class DEPatchInstance;
@class DEPatchLibrary;
@class DEPatchLibraryMain;
@class DEPatchPrototypeNameLookup;
@class DEPortBindingsState;
@class DEPortModel;
@class DEPortValuesManager;
@class DERendererInspector;
@class DEResourceManager;
@class DETypeInfo;
@class DEValue;
@class DEWirelessBroadcastState;

@protocol DEModelControllerBindingDataSource;
@protocol DEMainLookup;
@protocol DEPatchMain;

@interface DEInsertionModel (Mutations)

- (DEInsertionModel *)publishPort:(DEIdentifier)publishPortId
                          onPatch:(DEIdentifier)publishPortOwner
                 atInsertionPoint:(CGPoint)insertionPoint
                      changeTagTo:(DEIdentifier)publishedPortOverrideTag
             changeDefaultValueTo:(nullable DEValue *)defaultValue
                       nameLookup:(DEPatchPrototypeNameLookup *)lookup
                    bindingsState:(DEPortBindingsState *)bindingsState
                     patchLibrary:(DEPatchLibrary *)patchLibrary;

- (DEInsertionModel *)addOutputBindingForLayerPort:(DEPortModel *)layerPort
                                      onLayerPatch:(DEPatchInstance *)layerPatch
                                  atInsertionPoint:(CGPoint)insertionPoint
                                         withFocus:(DEEditorFocus *)focus;

- (DEInsertionModel *)addOutputBindingForLayerPort:(DEPortModel *)layerPort
                                      onLayerPatch:(DEPatchInstance *)layerPatch
                                  atInsertionPoint:(CGPoint)insertionPoint
                                     connectToPort:(DEIdentifier)port
                                             patch:(DEIdentifier)patch;

- (DEInsertionModel *)addConnection:(DEConnectionModel *)connection;

- (DEInsertionModel *)addDocumentComponentMain:(DEComponentAndValues *)newDocumentComponent;

- (DEInsertionModel *)addExternalComponentMain:(DEExternalComponent *)externalComponent;

// Doesn't support wireless - can be used by canvas/layers if we know the inserted patch isn't a wireless broadcaster
- (DEInsertionModel *)insertInstanceFromLibrary:(DELibraryInstance)instance mainLookup:(id<DEMainLookup>)mainLookup;
- (DEInsertionModel *)insertInstanceFromLibrary:(DELibraryInstance)instance
                                          focus:(DEEditorFocus *)focus
                                     mainLookup:(id<DEMainLookup>)mainLookup;
- (DEInsertionModel *)insertInstanceFromLibrary:(DELibraryInstance)instance
                                          focus:(DEEditorFocus *)focus
                                 mutationSource:(DEMutationSource)mutationSource
                                     mainLookup:(id<DEMainLookup>)mainLookup;

/// Inserts a layer in canvas, positioned in hierarchy based on selected and inserted layers.
- (DEInsertionModel *)insertLayerInstanceFromLibrary:(DELibraryInstance)libraryInstance
                                          mainLookup:(id<DEMainLookup>)mainLookup;

/// Inserts a layer in canvas, optionally as a child of the specified parent.
- (DEInsertionModel *)insertLayerInstanceFromLibrary:(DELibraryInstance)instance
                                           asChildOf:(nullable DELayer *)parent
                                          mainLookup:(id<DEMainLookup>)mainLookup;

/// Inserts a layer in canvas as the specific child of the specified parent.
- (DEInsertionModel *)insertLayerInstanceFromLibrary:(DELibraryInstance)libraryInstance
                                           asChildOf:(nonnull DELayer *)parent
                                             atIndex:(NSUInteger)index
                                          mainLookup:(id<DEMainLookup>)mainLookup;

- (DEInsertionModel *)insertLayerInstanceFromLibrary:(DELibraryInstance)libraryInstance
                                           asChildOf:(nonnull DELayer *)parent
                                             atIndex:(NSUInteger)index
                                      mutationSource:(DEMutationSource)mutationSource
                                          mainLookup:(id<DEMainLookup>)mainLookup;

/// Used to insert a patch with way too many configuration settings.
- (DEInsertionModel *)insertPatchFromLibrary:(DELibraryInstance)libraryInstance
                                patchLibrary:(nullable DEPatchLibrary *)patchLibrary
                     connectedToExistingPort:(nullable DEPortModel *)portModel
                  connectedToInsertedPortTag:(nullable NSNumber *)insertedPortTag
   preventInsertionBetweenExistingConnection:(BOOL)preventInsertionBetweenExistingConnection
                        baseStaticPortValues:(NSDictionary<NSNumber *, DEValue *> *)baseStaticPortValues
                      wirelessBroadcastState:(DEWirelessBroadcastState *)wirelessState
                             parentHierarchy:(DELayer *)parentHierarchy
                                       focus:(DEEditorFocus *)focus
                              mutationSource:(const DEMutationSource)mutationSource
                                  mainLookup:(id<DEMainLookup>)mainLookup;

- (DEInsertionModel *)addValues:(NSDictionary *)additionalValues;

- (DEInsertionModel *)addPortValuesToRemove:(NSSet<NSNumber *> *)additionalPortValuesToRemove;

// Rename Patches

- (DEInsertionModel *)setName:(NSString *)name forPatch:(DEIdentifier)patch;

// Change Scope for Wireless Broadcaster
/// Whether changing the scope of `patch` would disconnect global receivers, so the editor asks the user first: a global
/// broadcaster with receivers and no global broadcaster with its name and type above to take them over.
- (BOOL)changingScopeDisconnectsReceiversOfPatch:(DEIdentifier)patch composition:(DEComposition *)composition;

- (DEInsertionModel *)changeVariableScope:(DEPatchEditorDataVariableScope)variableScope
                                 forPatch:(DEIdentifier)patch
                              composition:(DEComposition *)composition;

// Change Type
- (DEInsertionModel *)changeTypeInfo:(DETypeInfo *)typeInfo
                            forPatch:(DEIdentifier)patch
                        patchLibrary:(DEPatchLibrary *)patchLibrary
                          portValues:(NSDictionary<NSNumber *, DEValue *> *)portValues;

- (DEInsertionModel *)changeTypeInfo:(DETypeInfo *)typeInfo
                            forPatch:(DEIdentifier)patch
                        patchLibrary:(DEPatchLibrary *)patchLibrary
                          portValues:(NSDictionary<NSNumber *, DEValue *> *)portValues
                     resourceManager:(nullable DEResourceManager *)resourceManager;

// Replace Patches with new Main
- (DEInsertionModel *)changeMain:(DEPatchLibraryMain *)main
                      forPatches:(NSArray<NSNumber *> *)patches
                      nameLookup:(DEPatchPrototypeNameLookup *)lookup
                      portValues:(NSDictionary<NSNumber *, DEValue *> *)portValues
                 replacedPatches:(NSArray<DEPatchInstance *> **)replacedPatches
            outNewPatchInstances:(NSArray<DEPatchInstance *> **)outNewPatchInstances
             brokeAnyConnections:(nullable BOOL *)brokeAnyConnections;

- (DEInsertionModel *)insertionModelByAddingMainForLibraryMain:(id<DEPatchMain>)main;

// Link / Unlink

- (DEInsertionModel *)relinkComponentInstance:(DEIdentifier)componentInstanceId
                              modelController:(DEModelController *)modelController
                              relinkedPatches:(NSArray<DEPatchInstance *> **)outRelinkedPatches;

// Layer Interactions

// TODO: allow specifying state to add interactions to

- (DEInsertionModel *)addTapForLayer:(DEPatchInstance *)layerPatch
                        patchLibrary:(DEPatchLibrary *)patchLibrary
                    atInsertionPoint:(CGPoint)insertionPoint
             outputConnectionPatchId:(DEIdentifier)outputConnectionPatchId
              outputConnectionPortId:(DEIdentifier)outputConnectionPortId
                          mainLookup:(id<DEMainLookup>)mainLookup;

- (DEInsertionModel *)addLongPressForLayer:(DEPatchInstance *)layerPatch
                              patchLibrary:(DEPatchLibrary *)patchLibrary
                          atInsertionPoint:(CGPoint)insertionPoint
                   outputConnectionPatchId:(DEIdentifier)outputConnectionPatchId
                    outputConnectionPortId:(DEIdentifier)outputConnectionPortId
                                mainLookup:(id<DEMainLookup>)mainLookup;

- (DEInsertionModel *)addDoubleTapForLayer:(DEPatchInstance *)layerPatch
                              patchLibrary:(DEPatchLibrary *)patchLibrary
                          atInsertionPoint:(CGPoint)insertionPoint
                   outputConnectionPatchId:(DEIdentifier)outputConnectionPatchId
                    outputConnectionPortId:(DEIdentifier)outputConnectionPortId
                                mainLookup:(id<DEMainLookup>)mainLookup;

- (DEInsertionModel *)addDragForLayer:(DEPatchInstance *)layerPatch
                         patchLibrary:(DEPatchLibrary *)patchLibrary
                        bindingsState:(DEPortBindingsState *)bindingsState
                     atInsertionPoint:(CGPoint)insertionPoint
                          canvasState:(DECanvasStateModel *)canvasState
                    connectionManager:(DEEditorConnectionManager *)connectionManager
                           mainLookup:(id<DEMainLookup>)mainLookup;

- (DEInsertionModel *)addHoverForLayer:(DEPatchInstance *)layerPatch
                          patchLibrary:(DEPatchLibrary *)patchLibrary
                      atInsertionPoint:(CGPoint)insertionPoint
               outputConnectionPatchId:(DEIdentifier)outputConnectionPatchId
                outputConnectionPortId:(DEIdentifier)outputConnectionPortId;

- (DEInsertionModel *)addLayerInfoForLayer:(DEPatchInstance *)layerPatch
                              patchLibrary:(DEPatchLibrary *)patchLibrary
                          atInsertionPoint:(CGPoint)insertionPoint
                                mainLookup:(id<DEMainLookup>)mainLookup;

// Layer Interactions that also add vector bindings

- (DEInsertionModel *)addScrollPatchForLayer:(DEPatchInstance *)layerPatch
                                patchLibrary:(DEPatchLibrary *)patchLibrary
                             layerPortValues:(NSDictionary *)layerPortValues
                               bindingsState:(DEPortBindingsState *)bindingsState
                            atInsertionPoint:(CGPoint)insertionPoint
                              componentIndex:(NSUInteger)componentIndex
                                 canvasState:(DECanvasStateModel *)canvasState
                           connectionManager:(DEEditorConnectionManager *)connectionManager
                                  mainLookup:(id<DEMainLookup>)mainLookup;

- (DEInsertionModel *)addPopSwitchPatchForLayer:(DEPatchInstance *)layerPatch
                                   patchLibrary:(DEPatchLibrary *)patchLibrary
                                layerPortValues:(NSDictionary *)layerPortValues
                                  bindingsState:(DEPortBindingsState *)bindingsState
                               atInsertionPoint:(CGPoint)insertionPoint
                                 componentIndex:(NSUInteger)componentIndex
                                    canvasState:(DECanvasStateModel *)canvasState
                              connectionManager:(DEEditorConnectionManager *)connectionManager
                                     mainLookup:(id<DEMainLookup>)mainLookup;

- (DEInsertionModel *)focus:(DEEditorFocus *)focus;

- (DEInsertionModel *)focusInsertedLayersSinceInsertionModel:(DEInsertionModel *)insertionModel;

- (DEInsertionModel *)modelBySettingDefaultsToSetValuesOnPatch:(DEPatchInstance *)patch values:(NSDictionary *)values;

// Merges insertion model into parent insertion model, adding to layer hierarchy based on focus.
- (DEInsertionModel *)modelByMergingIntoParentInsertionModel:(DEInsertionModel *)parentInsertionModel
                                      insertInsideIfPossible:(const BOOL)insertInsideIfPossible
                                                  mainLookup:(id<DEMainLookup>)mainLookup;
- (DEInsertionModel *)modelByMergingIntoParentInsertionModel:(DEInsertionModel *)parentInsertionModel
                                                   withFocus:(DEEditorFocus *)focus
                                      insertInsideIfPossible:(const BOOL)insertInsideIfPossible
                                                  mainLookup:(id<DEMainLookup>)mainLookup;

/// Returns the updated insertion model with the updated editor data from block result.
- (DEInsertionModel *)modelByUpdatingEditorDataWithBlock:
  (DEPatchEditorData * (^_Nonnull)(DEPatchEditorData *editorData))editorDataBlock;

- (DEInsertionModel *)modelByDeconstructingInstanceWithIdentifier:(DEIdentifier)identifier
                                                       mainLookup:(id<DEMainLookup>)mainLookup
                                                portValuesManager:(DEPortValuesManager *)portValuesManager
                                                 outAddedPatchIDs:(NSArray<NSNumber *> **)addedPatchIDs
                                                     invalidError:(NSError *_Nullable __autoreleasing *_Nullable)error;

- (DEInsertionModel *)modelByUngroupingLayers:(NSArray<NSNumber *> *)groups
                                      inPatch:(DEPatchContainer *)currentContainer
                            rendererInspector:(DERendererInspector *)rendererInspector
                            bindingDataSource:(id<DEModelControllerBindingDataSource> const)bindingDataSource
                            portValuesManager:(DEPortValuesManager *)portValuesManager
                                   mainLookup:(id<DEMainLookup>)mainLookup;

/// Updates the current insertion model by updating the canvas position
/// on the patch related with the artboard state.
- (DEInsertionModel *)modelByMovingArtboard:(DEIdentifier)artboardState
                                   position:(CGPoint)position
                              inComposition:(DEComposition *)composition;

/// Updates the current insertion model by updating the canvas size
/// on the patch related with the artboard state.
- (DEInsertionModel *)modelByResizingArtboard:(DEIdentifier)artboardState
                                         size:(CGSize)size
                                inComposition:(DEComposition *)composition;

/*
 This is a shortcut for running modelWithUpdate: on the patch/container of
 this insertionModel.
 */
- (DEInsertionModel *)modelByUpdatingSubpatch:(DEPatchInstance *)subpatch;

/// Updates the current insertion model by pushing down all connections and values up until the specified port
- (DEInsertionModel *)modelByPushingDownConnectionsAndNonDefaultValues:(DEIdentifier)patch
                                                                  port:(DEIdentifier)port
                                                     portValuesManager:(DEPortValuesManager *)portValuesManager
                                                     connectionManager:(DEEditorConnectionManager *)connectionManager;

@end
