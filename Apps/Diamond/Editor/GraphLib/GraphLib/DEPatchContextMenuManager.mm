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

#import "DEPatchContextMenuManager.h"

#import <DEReportObjC/DEReportObjC.h>
#import <EditorLib/DEPatchLibraryInfo.h>
#import <EditorLib/DEPatchLibraryMain.h>
#import <Model/DEPatchEditorData.h>
#import <Model/DEPatchInstance+TypeVariance.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPatchTypeVarianceResolver.h>
#import <Model/DEResourceInfo+Utils.h>
#import <Model/DETypeInfo.h>
#import <Utils/DESafeAccess.h>

#import "DEPatchContextMenu.h"

@implementation DEPatchContextMenuTypeInfoHelper
@end

@implementation DEPatchContextMenuManager

- (NSMenu *)menuForPatchInstance:(DEPatchInstance *)patchInstance
         canEditCurrentContainer:(BOOL)canEditCurrentContainer
                    patchLibrary:(DEPatchLibrary *)library
            typeVarianceResolver:(id<DEPatchTypeVarianceResolver>)typeVarianceResolver
                 resourceManager:(DEResourceManager *)resourceManager
                 editorInterface:(id<DEEditorControllerInterface>)editorInterface
{
  _patch = patchInstance;
  return [DEPatchContextMenu menuForPatchInstance:patchInstance
                          canEditCurrentContainer:canEditCurrentContainer
                                     patchLibrary:library
                             typeVarianceResolver:typeVarianceResolver
                                  resourceManager:resourceManager
                                  editorInterface:editorInterface
                                      menuManager:self];
}

- (nullable NSMenu *)typeChangeMenuForPatchInstance:(DEPatchInstance *)patchInstance
                               typeVarianceResolver:(id<DEPatchTypeVarianceResolver>)typeVarianceResolver
                                    resourceManager:(DEResourceManager *)resourceManager
{
  _patch = patchInstance;
  return [DEPatchContextMenu typeChangeMenuForPatchInstance:patchInstance
                                       typeVarianceResolver:typeVarianceResolver
                                            resourceManager:resourceManager
                                                menuManager:self];
}

- (nullable NSMenu *)variableScopeChangeMenuForPatchInstance:(DEPatchInstance *)patchInstance
{
  _patch = patchInstance;
  return [DEPatchContextMenu variableScopeChangeMenuForPatchInstance:patchInstance menuManager:self];
}

- (BOOL)validateMenuItem:(NSMenuItem *)menuItem
{
  if (menuItem.action == @selector(changeNumberOfInputsForPatch:)) {
    // Add a check mark next to the item that matches the current number of inputs in the patch.
    NSUInteger itemNumber = DESafeNumber(menuItem.representedObject).unsignedIntValue;
    menuItem.state = (itemNumber == _patch.inputCountVariant) ? NSControlStateValueOn : NSControlStateValueOff;
  } else if (menuItem.action == @selector(changeNumberOfOutputsForPatch:)) {
    // Add a check mark next to the item that matches the current number of inputs in the patch.
    NSUInteger itemNumber = DESafeNumber(menuItem.representedObject).unsignedIntValue;
    menuItem.state = (itemNumber == _patch.outputCountVariant) ? NSControlStateValueOn : NSControlStateValueOff;
  } else if (menuItem.action == @selector(changeTypeForPatch:)) {
    DETypeInfo *typeInfo = DESafeCastToClass(menuItem.representedObject, DEPatchContextMenuTypeInfoHelper).typeInfo;

    // We still want legacy patches to show a selected type otherwise nothing is selected which looks wierd.
    typeInfo = DETypeInfoForLegacyTypeInfo(typeInfo);

    BOOL match =
      (typeInfo.type == self.patch.typeVariant && DEValueSubtypesAreEqual(typeInfo.subtype, self.patch.subtypeVariant));
    menuItem.state = match ? NSControlStateValueOn : NSControlStateValueOff;
  } else if (menuItem.action == @selector(changeVariableScopeForPatch:)) {
    // Add a check next to the selected scope for wireless broadcasters
    NSNumber *variableScopeNumber = DESafeNumber(menuItem.representedObject);
    DEPatchEditorDataVariableScope variableScope =
      (DEPatchEditorDataVariableScope)variableScopeNumber.unsignedIntegerValue;
    menuItem.state =
      (variableScope == _patch.editorData.variableScope) ? NSControlStateValueOn : NSControlStateValueOff;
  }

  return YES;
}

- (void)showInfoForPatch:(id)sender
{
  [self.delegate contextMenuShowInfoforPatch:self.patch];
}

- (void)showEditorForPatch:(id)sender
{
  [self.delegate contextMenuShowEditorforPatch:self.patch];
}

- (void)groupPatches:(id)sender
{
  [self.delegate contextMenuGroupPatches:self.patch];
}

- (void)ungroupPatches:(id)sender
{
  [self.delegate contextMenuUngroupPatches:self.patch];
}

- (void)alignLeft:(id)sender
{
  [self.delegate contextMenuAlignLeft:self.patch];
}

- (void)alignRight:(id)sender
{
  [self.delegate contextMenuAlignRight:self.patch];
}

- (void)alignTop:(id)sender
{
  [self.delegate contextMenuAlignTop:self.patch];
}

- (void)alignBottom:(id)sender
{
  [self.delegate contextMenuAlignBottom:self.patch];
}

- (void)commentAround:(id)sender
{
  [self.delegate contextMenuCommentAround:self.patch];
}

- (void)resetToDefaults:(id)sender
{
  [self.delegate contextMenuResetToDefaults:self.patch];
}

- (void)layoutPatches:(id)sender
{
  [self.delegate contextMenuLayoutPatches:self.patch];
}

- (void)editMainComponent:(id)sender
{
  [self.delegate contextMenuEditMainComponent:self.patch];
}

- (void)inspectComponentInstance:(id)sender
{
  [self.delegate contextMenuInspectComponentInstance:self.patch];
}

- (BOOL)canAddToLibrary:(id)sender
{
  return [self.delegate contextMenuCanAddToLibrary:self.patch];
}

- (NSString *)menuTitleAddToLibrary:(id)sender
{
  return [self.delegate contextMenuTitleToAddLibrary:self.patch];
}

- (void)addToLibrary:(id)sender
{
  [self.delegate contextMenuAddToLibrary:self.patch];
}

- (void)unlinkFromLibrary:(id)sender
{
  [self.delegate contextMenuUnlinkFromLibrary:self.patch];
}

- (void)relinkFromLibrary:(id)sender
{
  [self.delegate contextMenuRelinkFromLibrary:self.patch];
}

- (void)changeTypeForPatch:(id)idSender
{
  NSMenuItem *sender = DESafeCastToClass(idSender, NSMenuItem);
  DEPatchContextMenuTypeInfoHelper *typeInfoHelper =
    DESafeCastToClass([sender representedObject], DEPatchContextMenuTypeInfoHelper);
  DETypeInfo *typeInfo = typeInfoHelper.typeInfo;
  [self.delegate contextMenuChangeType:typeInfo.type andSubtype:typeInfo.subtype forPatch:self.patch];
}

- (void)changeVariableScopeForPatch:(id)idSender
{
  NSMenuItem *sender = DESafeCastToClass(idSender, NSMenuItem);
  // get the appropriate type for scope from the sender
  NSNumber *variableScopeNumber = DESafeNumber([sender representedObject]);
  DEPatchEditorDataVariableScope variableScope =
    (DEPatchEditorDataVariableScope)variableScopeNumber.unsignedIntegerValue;
  [self.delegate contextMenuChangeVariableScope:variableScope forPatch:self.patch];
}

- (void)changeNumberOfInputsForPatch:(id)idSender
{
  NSMenuItem *sender = DESafeCastToClass(idSender, NSMenuItem);
  NSNumber *count = DESafeNumber([sender representedObject]);
  [self.delegate contextMenuChangeNumberOfInputs:count.unsignedIntegerValue forPatch:self.patch];
}

- (void)replacePatchForPatch:(id)idSender
{
  NSMenuItem *sender = DESafeCastToClass(idSender, NSMenuItem);
  DEPatchLibraryMain *main = DESafeCastToClass([sender representedObject], DEPatchLibraryMain);
  if (main) {
    [self.delegate contextMenuChangePrototype:main.libraryInfo.prototype forPatch:self.patch];
  } else {
    DEReportMustFix(@"Unexpected object in replacePatchForPatch: %@", sender.representedObject);
  }
}

- (void)replacePatchWith:(id)sender
{
  [self.delegate contextMenuReplacePatch:self.patch];
}

- (void)changeNumberOfOutputsForPatch:(id)idSender
{
  NSMenuItem *sender = DESafeCastToClass(idSender, NSMenuItem);
  NSNumber *count = DESafeNumber([sender representedObject]);
  [self.delegate contextMenuChangeNumberOfOutputs:count.unsignedIntegerValue forPatch:self.patch];
}

- (NSURL *)_fileURLFromBookmarkURL:(NSURL *)url
{
  NSData *bookmark = [NSData dataWithContentsOfURL:url];
  BOOL bookmarkIsStale = NO;
  NSError *theError = nil;
  NSURL *bookmarkURL = [NSURL URLByResolvingBookmarkData:bookmark
                                                 options:NSURLBookmarkResolutionWithoutUI
                                           relativeToURL:nil
                                     bookmarkDataIsStale:&bookmarkIsStale
                                                   error:&theError];

  if (bookmarkIsStale || (theError != nil)) {
    return nil;
  }
  return bookmarkURL;
}

- (void)openLiveFileInExternalEditor:(id)sender
{
  NSURL *url = [_resource URLForType:DEResourceInfoURLTypeBookmark];
  NSURL *bookmarkURL = [self _fileURLFromBookmarkURL:url];
  if (bookmarkURL) {
    [[NSWorkspace sharedWorkspace] openURL:bookmarkURL];
  }
}

- (void)openInExternalEditor:(id)sender
{
  NSURL *url = [_resource URLForType:DEResourceInfoURLTypeFile];
  if (url) {
    [[NSWorkspace sharedWorkspace] openURL:url];
  }
}

- (void)openJavascriptConsole:(id)sender
{
  [self.delegate contextMenuOpenJavascriptConsole:self.patch];
}

- (void)openWithSelectedApp:(id)sender
{
  NSMenuItem *item = DESafeCastToClass(sender, NSMenuItem);
  NSURL *appURL = DESafeCastToClass(item.representedObject, NSURL);
  NSURL *url = [_resource URLForType:DEResourceInfoURLTypeFile];
  if (url) {
    [[NSWorkspace sharedWorkspace] openURLs:@[ url ]
                       withApplicationAtURL:appURL
                              configuration:[NSWorkspaceOpenConfiguration configuration]
                          completionHandler:nil];
  }
}

- (void)replaceWithBroadcaster:(id)sender
{
  [self.delegate contextMenuReplaceWithBroadcaster:self.targetPortID forPatch:self.patch];
}

- (void)outputToLoopBuilder:(id)sender
{
  [self.delegate contextMenuOutputToLoopBuilder:self.targetPortID forPatch:self.patch];
}

@end
