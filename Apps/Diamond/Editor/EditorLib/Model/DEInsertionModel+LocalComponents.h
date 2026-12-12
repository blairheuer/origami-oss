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
#import <Model/DEPatchModel.h>
#import <Model/DIdentifierMutableDictionary.h>

@class DEComposition;
@class DEDeviceInfo;
@class DEEditorConnectionManager;
@class DEPatchLibrary;
@class DEPatchPrototypeNameLookup;
@class DEPatchViewLayout;
@class DEPortBindingsState;
@class DERendererInspector;

NS_ASSUME_NONNULL_BEGIN

@protocol DEMainLookup;

struct DEDocumentComponentCreationResult {
  DEInsertionModel *insertionModel = nil;
  DEComponentAndValues *main = nil;
  DEPatchInstance *insertedInstance = nil;
};

@interface DEInsertionModel (LocalComponents)

- (DEInsertionModel *)createComponentWithName:(NSString *)name
                          withSelectedPatches:(NSArray<NSNumber *> *)selectedPatches
                                   portValues:(DIdentifierDictionary<DEValue *> *)portValues
                                       device:(DEDeviceInfo *const)device
                                 patchLibrary:(DEPatchLibrary *)patchLibrary
                            connectionManager:(DEEditorConnectionManager *)connectionManager
                                 bindingState:(DEPortBindingsState *)bindingsState
                            rendererInspector:(nullable DERendererInspector *)inspector
                                   mainLookup:(id<DEMainLookup>)mainLookup
                                 patchLayouts:(nullable DIdentifierDictionary<DEPatchViewLayout *> *)patchLayouts
                     patchPrototypeNameLookup:(DEPatchPrototypeNameLookup *)patchPrototypeNameLookup;

- (DEDocumentComponentCreationResult)
  createDocumentComponentWithPatches:(NSArray<NSNumber *> *)inputLayerAndPatchIdentifiers
                                name:(NSString *)name
                     uniquePrototype:(NSString *)prototype
                          portValues:(DIdentifierDictionary<DEValue *> *)graphPortValues
                        patchLibrary:(DEPatchLibrary *)patchLibrary
                       bindingsState:(DEPortBindingsState *)bindingsState
                   connectionManager:(DEEditorConnectionManager *)connectionManager
                              device:(nullable DEDeviceInfo *)device
                   rendererInspector:(nullable DERendererInspector *)inspector
                          mainLookup:(id<DEMainLookup>)mainLookup
                        patchLayouts:(nullable DIdentifierDictionary<DEPatchViewLayout *> *)patchLayouts
            patchPrototypeNameLookup:(DEPatchPrototypeNameLookup *)patchPrototypeNameLookup;

/**
 A new document component with nothing in it, added to the composition without an instance anywhere. A layer component
 holds one Group (its top layer, where its layers go) and publishes the Group's Enable, Position, Position Type and Anchor,
 as Create Component does; a patch component starts with no patches. Nothing is measured, so no canvas is needed.
 */
- (DEDocumentComponentCreationResult)createEmptyDocumentComponentWithName:(NSString *)name
                                                          uniquePrototype:(NSString *)prototype
                                                                  isLayer:(BOOL)isLayer
                                                             patchLibrary:(DEPatchLibrary *)patchLibrary
                                                        connectionManager:(DEEditorConnectionManager *)connectionManager
                                                            bindingsState:(DEPortBindingsState *)bindingsState
                                                 patchPrototypeNameLookup:
                                                   (DEPatchPrototypeNameLookup *)patchPrototypeNameLookup;

/// Renames local main component and all its instances in the Composition (root and other local components) that match the criteria.
/// can return nil if the operation is not valid.
+ (nullable instancetype)renameLocalComponent:(DEComponent *)component
                                inComposition:(DEComposition *)composition
                                     withName:(NSString *)name;

@end

NS_ASSUME_NONNULL_END
