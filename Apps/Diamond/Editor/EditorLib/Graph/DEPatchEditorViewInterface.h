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

#ifndef DE_DEPatchEditorViewInterface_h
#define DE_DEPatchEditorViewInterface_h

#import <Model/DEIdentifier.h>
#import <Model/DEValueType.h>

@class DEPatchEditorView;
@class DEPatchGraphNavigationBarView;
@class DEPatchInstance;
@class DEPortModel;

// Well defined communication between patch editor view and its controller
@protocol DEPatchEditorViewInterface <NSObject>

- (void)viewWillLayout;
- (void)viewDidLayout;

- (void)editorViewDidBeginDragMove;
- (void)editorViewDidEndDragMove;

- (void)editorViewDidBeginEditingPorts;
- (void)editorViewDidEndEditingPorts;

- (void)editorViewDidScrollVisibleViewport:(CGRect)visibleViewPort;

// Insertion
- (BOOL)editorViewCanBeginInsertion:(DEPatchEditorView *)editorView;
// If hotkey is non-nil we will try and insert the patch matching the hotkey
- (void)editorView:(DEPatchEditorView *)editorView
  beginPatchInsertionAtPoint:(CGPoint)pointInEditorView
                   portModel:(DEPortModel *)port
                 patchHotkey:(NSString *)patchHotkey
            withModifierMask:(NSEventModifierFlags)modifierMask;
// This can be called from the patch editor view to notify that the current patch
// being inserted should be inserted. If no insertion is happening, this will throw an error
- (void)editorViewShouldInsertSelectedPatch:(DEPatchEditorView *)editorView;

// REVIEW this is going to get out of hand if we support more actions on specific kinds of patches.
// Where should the handling for patch-specific actions go?  We don't have nodes or controllers for specific patches...
- (void)editorView:(DEPatchEditorView *)editorView
  changeNumberOfInputs:(NSUInteger)numberOfInputs
              forPatch:(DEPatchInstance *)patch;
- (void)editorView:(DEPatchEditorView *)editorView
  changeNumberOfOutputs:(NSUInteger)numberOfOutputs
               forPatch:(DEPatchInstance *)patch;

- (void)editorView:(DEPatchEditorView *)editorView
  changeVariableScope:(DEPatchEditorDataVariableScope)variableScope
             forPatch:(DEPatchInstance *)patch;
- (void)editorView:(DEPatchEditorView *)editorView
        changeType:(DEValueType)type
        andSubtype:(DEValueSubtype)subtype
          forPatch:(DEPatchInstance *)patch;
- (void)editorView:(DEPatchEditorView *)editorView
   changePrototype:(NSString *)prototype
          forPatch:(DEPatchInstance *)patch;

- (void)editorView:(DEPatchEditorView *)editorView showInfoForPatchInstance:(DEPatchInstance *)instance;
- (void)editorView:(DEPatchEditorView *)editorView showEditorForPatchInstance:(DEPatchInstance *)instance;
- (void)editorView:(DEPatchEditorView *)editorView groupPatchesWithPatch:(DEPatchInstance *)patch;
- (void)editorView:(DEPatchEditorView *)editorView ungroupPatchesWithPatch:(DEPatchInstance *)patch;
- (void)editorView:(DEPatchEditorView *)editorView alignLeftForPatch:(DEPatchInstance *)patch;
- (void)editorView:(DEPatchEditorView *)editorView alignRightForPatch:(DEPatchInstance *)patch;
- (void)editorView:(DEPatchEditorView *)editorView alignTopForPatch:(DEPatchInstance *)patch;
- (void)editorView:(DEPatchEditorView *)editorView alignBottomForPatch:(DEPatchInstance *)patch;
- (void)editorView:(DEPatchEditorView *)editorView editMainComponent:(DEPatchInstance *)patch;
- (void)editorView:(DEPatchEditorView *)editorView inspectComponentInstance:(DEPatchInstance *)patch;
- (void)editorView:(DEPatchEditorView *)editorView addComponentToLibrary:(NSString *)componentPrototype;
- (BOOL)editorView:(DEPatchEditorView *)editorView canAddComponentToLibrary:(NSString *)componentPrototype;
- (NSString *)editorView:(DEPatchEditorView *)editorView menuTitleForAddingPatchToLibrary:(DEPatchInstance *)patch;
- (void)editorView:(DEPatchEditorView *)editorView unlinkPatchFromLibrary:(DEPatchInstance *)patch;
- (void)editorView:(DEPatchEditorView *)editorView relinkPatchFromLibrary:(DEPatchInstance *)patch;
- (void)showPatchPickerForReplacement:(DEPatchInstance *)patch;

- (BOOL)editorView:(DEPatchEditorView *)editorView canGroupPatchesWithPatch:(DEPatchInstance *)patch;
- (BOOL)editorView:(DEPatchEditorView *)editorView canUngroupPatchesWithPatch:(DEPatchInstance *)patch;
- (BOOL)editorView:(DEPatchEditorView *)editorView isMultipleSelectionForPatch:(DEPatchInstance *)patch;

- (BOOL)editorView:(DEPatchEditorView *)editorView canRelink:(DEPatchInstance *)patch;
- (NSString *)editorView:(DEPatchEditorView *)editorView menuRelinkTitle:(DEPatchInstance *)patch;
- (BOOL)editorView:(DEPatchEditorView *)editorView canUnlink:(DEPatchInstance *)patch;
- (NSString *)editorView:(DEPatchEditorView *)editorView menuUnlinkTitle:(DEPatchInstance *)patch;

// Connection dragging
- (void)editorView:(DEPatchEditorView *)editorView
  beganConnectionDraggingFromPort:(DEIdentifier)port
                          onPatch:(DEIdentifier)patch
                         location:(CGPoint)point
                          isInput:(BOOL)isInput;
- (BOOL)editorViewDidBeginDraggingExistingConnection:(DEPatchEditorView *)editorView;
- (void)editorView:(DEPatchEditorView *)editorView continuedConnectionDraggingToLocation:(CGPoint)point;
- (void)editorView:(DEPatchEditorView *)editorView endedConnectionDraggingToLocation:(CGPoint)point;
- (void)editorViewCancelConnectionDragging:(DEPatchEditorView *)editorView;

// Clicking on Ports
- (void)editorView:(DEPatchEditorView *)editorView
  mouseDownOnPortDot:(DEIdentifier)port
               patch:(DEIdentifier)patch
             isInput:(BOOL)isInput;

- (void)addCommentPatchInRect:(CGRect)contentCoordRect;
- (void)addCommentPatchInRect:(CGRect)contentCoordRect commentTitle:(NSString *_Nullable)title;

// Wireless
- (void)wirelessReceiver:(DEIdentifier)receiverId shouldConnectToBroadcaster:(DEIdentifier)broadcasterId;
- (void)wirelessReceiver:(DEIdentifier)receiverId
  shouldConnectToGlobalBroadcasterWithType:(DETypeInfo *)broadcasterTypeInfo
                                   andName:(NSString *)broadcasterName;
- (void)globalWirelessReceiverRemoveConnection:(DEIdentifier)patchIdentifier;

- (BOOL)editorViewCanEditCurrentContainer:(DEPatchEditorView *)editorView;

- (DEPatchGraphNavigationBarView *)navigationBarView;

@end
#endif // DE_DEPatchEditorViewInterface_h
