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

#import <EditorLib/DEInsertionModelMainLookup.h>
#import <EditorLib/DEModelController.h>
#import <EditorModel/DEInsertionModel.h>
#import <Model/DEComponentUnlinkInfo.h>
#import <Model/DEIdentifier.h>

@protocol DEStaticPortValueReader;

@interface DEInsertionModel (Unlinking)

/**
 Unlinks the component instance with the given identifier and optionally
 renames both the new component and the instance with the optional name.

 @param instanceIdentifier the identifier of the Component Instance contained in
 the PatchContainer of this InsertionModel.
 @param name optional, the new name for both the new Component Main and
 the instance.
 @param mainLookup a DEMainLookup that can find the Mains of the instances
 contained in the PatchContainer for this InsertionModel.

 @param staticValueReader a DEStaticPortValueReader that can read the static values
 of the instances contained in the PatchContainer of this
 InsertionModel

 @returns an InsertionModel with the updated container so that the given instance
 is unlinked, optionally renamed.
 */
- (instancetype)unlinkComponents:(NSArray<DEComponentUnlinkInfo *> *)extraComponentUnlinkInfos
                       usingName:(nullable NSString *)name
                      mainLookup:(DEInsertionModelMainLookup *)mainLookup
               staticValueReader:(id<DEStaticPortValueReader>)staticValueReader
                 modelController:(DEModelController *)modelController
                 unlinkedPatches:(NSArray<DEPatchInstance *> **)outUnlinkedPatches;

@end
