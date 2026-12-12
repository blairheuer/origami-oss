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

#ifndef DE_DEPatchContextMenu_h
#define DE_DEPatchContextMenu_h

#import <AppKit/AppKit.h>
#import <Model/DEPatchEditorData.h>
#import <Model/DEValueType.h>

@class DEPatchContextMenuManager;
@class DEPatchInstance;
@class DEPatchLibrary;
@class DEResourceManager;
@protocol DEEditorControllerInterface;
@protocol DEPatchTypeVarianceResolver;

@interface DEPatchContextMenu : NSObject

+ (NSMenu *)menuForPatchInstance:(DEPatchInstance *)patchInstance
         canEditCurrentContainer:(BOOL)canEditCurrentContainer
                    patchLibrary:(DEPatchLibrary *)library
            typeVarianceResolver:(id<DEPatchTypeVarianceResolver>)typeVarianceResolver
                 resourceManager:(DEResourceManager *)resourceManager
                 editorInterface:(id<DEEditorControllerInterface>)editorInterface
                     menuManager:(DEPatchContextMenuManager *)manager;

+ (nullable NSMenu *)variableScopeChangeMenuForPatchInstance:(DEPatchInstance *)patchInstance
                                                 menuManager:(DEPatchContextMenuManager *)manager;

+ (nullable NSMenu *)typeChangeMenuForPatchInstance:(DEPatchInstance *)patchInstance
                               typeVarianceResolver:(id<DEPatchTypeVarianceResolver>)typeVarianceResolver
                                    resourceManager:(DEResourceManager *)resourceManager
                                        menuManager:(DEPatchContextMenuManager *)manager;

+ (void)appendOutputPortItemsToMenu:(NSMenu *)menu
                            forPort:(DEIdentifier)portID
                            ofPatch:(DEPatchInstance *)patchInstance
                        menuManager:(DEPatchContextMenuManager *)manager;

@end
#endif // DE_DEPatchContextMenu_h
