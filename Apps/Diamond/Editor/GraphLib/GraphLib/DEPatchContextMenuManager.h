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

#ifndef DE_DEPatchContextMenuManager_h
#define DE_DEPatchContextMenuManager_h

#import <AppKit/AppKit.h>
#import <Model/DEPatchEditorData.h>
#import <Model/DEValueType.h>

@class DEPatchInstance;
@class DEPatchLibrary;
@class DEResourceInfo;
@class DEResourceManager;
@protocol DEEditorControllerInterface;
@protocol DEPatchTypeVarianceResolver;

@interface DEPatchContextMenuTypeInfoHelper : NSObject
@property (nonatomic, copy) NSString *name;
@property (nonatomic, strong) DETypeInfo *typeInfo;
@end

@protocol DEPatchContextMenuDelegate <NSObject>

- (void)contextMenuChangeNumberOfInputs:(NSUInteger)inputCount forPatch:(DEPatchInstance *)patch;
- (void)contextMenuChangeNumberOfOutputs:(NSUInteger)outputCount forPatch:(DEPatchInstance *)patch;
- (void)contextMenuChangeVariableScope:(DEPatchEditorDataVariableScope)variableScope forPatch:(DEPatchInstance *)patch;
- (void)contextMenuChangeType:(DEValueType)type andSubtype:(DEValueSubtype)subtype forPatch:(DEPatchInstance *)patch;
- (void)contextMenuChangePrototype:(NSString *)prototype forPatch:(DEPatchInstance *)patch;
- (void)contextMenuShowInfoforPatch:(DEPatchInstance *)patch;
- (void)contextMenuShowEditorforPatch:(DEPatchInstance *)patch;
- (void)contextMenuGroupPatches:(DEPatchInstance *)patch;
- (void)contextMenuUngroupPatches:(DEPatchInstance *)patch;
- (void)contextMenuAlignLeft:(DEPatchInstance *)patch;
- (void)contextMenuAlignRight:(DEPatchInstance *)patch;
- (void)contextMenuAlignTop:(DEPatchInstance *)patch;
- (void)contextMenuAlignBottom:(DEPatchInstance *)patch;
- (void)contextMenuCommentAround:(DEPatchInstance *)patch;
- (void)contextMenuResetToDefaults:(DEPatchInstance *)patch;
- (void)contextMenuLayoutPatches:(DEPatchInstance *)patch;
- (void)contextMenuEditMainComponent:(DEPatchInstance *)patch;
- (void)contextMenuInspectComponentInstance:(DEPatchInstance *)patch;
- (BOOL)contextMenuCanAddToLibrary:(DEPatchInstance *)patch;
- (NSString *)contextMenuTitleToAddLibrary:(DEPatchInstance *)patch;
- (void)contextMenuAddToLibrary:(DEPatchInstance *)patch;
- (BOOL)contextMenuCanUnlink:(DEPatchInstance *)patch;
- (void)contextMenuUnlinkFromLibrary:(DEPatchInstance *)patch;
- (BOOL)contextMenuCanRelink:(DEPatchInstance *)patch;
- (void)contextMenuRelinkFromLibrary:(DEPatchInstance *)patch;
- (void)contextMenuReplacePatch:(DEPatchInstance *)patch;
- (NSString *)contextMenuTitleForUnlinkComponent:(DEPatchInstance *)patch;
- (NSString *)contextMenuTitleForRelinkComponent:(DEPatchInstance *)patch;
- (BOOL)contextMenuCanGroupPatches:(DEPatchInstance *)patch;
- (BOOL)contextMenuCanUngroupPatches:(DEPatchInstance *)patch;
- (BOOL)contextMenuIsMultipleSelection:(DEPatchInstance *)patch;
- (void)contextMenuOpenJavascriptConsole:(DEPatchInstance *)patch;

- (void)contextMenuOutputToLoopBuilder:(DEIdentifier)portID forPatch:(DEPatchInstance *)patch;
- (void)contextMenuReplaceWithBroadcaster:(DEIdentifier)portID forPatch:(DEPatchInstance *)patch;

@end

@interface DEPatchContextMenuManager : NSObject <NSMenuItemValidation>

- (NSMenu *)menuForPatchInstance:(DEPatchInstance *)patchInstance
         canEditCurrentContainer:(BOOL)canEditCurrentContainer
                    patchLibrary:(DEPatchLibrary *)library
            typeVarianceResolver:(id<DEPatchTypeVarianceResolver>)typeVarianceResolver
                 resourceManager:(DEResourceManager *)resourceManager
                 editorInterface:(id<DEEditorControllerInterface>)editorInterface;

- (nullable NSMenu *)variableScopeChangeMenuForPatchInstance:(DEPatchInstance *)patchInstance;

- (nullable NSMenu *)typeChangeMenuForPatchInstance:(DEPatchInstance *)patchInstance
                               typeVarianceResolver:(id<DEPatchTypeVarianceResolver>)typeVarianceResolver
                                    resourceManager:(DEResourceManager *)resourceManager;

@property (nonatomic, weak) id<DEPatchContextMenuDelegate> delegate;
@property (nonatomic, strong) DEPatchInstance *patch;
@property (nonatomic, strong) DEResourceInfo *resource;
@property (nonatomic, assign) DEIdentifier targetPortID;

/*
 * propagation events back to the editor from a menu
 */
- (void)changeNumberOfInputsForPatch:(id)sender;
- (void)changeNumberOfOutputsForPatch:(id)sender;
- (void)changeTypeForPatch:(id)sender;
- (void)changeVariableScopeForPatch:(id)sender;
- (void)openInExternalEditor:(id)sender;
- (void)openJavascriptConsole:(id)sender;
- (void)openLiveFileInExternalEditor:(id)sender;
- (void)openWithSelectedApp:(id)sender;
- (void)replacePatchForPatch:(id)sender;
- (void)showInfoForPatch:(id)sender;
- (void)showEditorForPatch:(id)sender;
- (void)groupPatches:(id)sender;
- (void)ungroupPatches:(id)sender;
- (void)alignLeft:(id)sender;
- (void)alignRight:(id)sender;
- (void)alignTop:(id)sender;
- (void)alignBottom:(id)sender;
- (void)commentAround:(id)sender;
- (void)resetToDefaults:(id)sender;
- (void)layoutPatches:(id)sender;
- (void)editMainComponent:(id)sender;
- (void)inspectComponentInstance:(id)sender;
- (void)addToLibrary:(id)sender;
- (void)unlinkFromLibrary:(id)sender;
- (void)relinkFromLibrary:(id)sender;
- (void)replacePatchWith:(id)sender;
- (BOOL)canAddToLibrary:(id)sender;
- (NSString *)menuTitleAddToLibrary:(id)sender;

- (void)outputToLoopBuilder:(id)sender;
- (void)replaceWithBroadcaster:(id)sender;

@end
#endif // DE_DEPatchContextMenuManager_h
