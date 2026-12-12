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

#import <Foundation/Foundation.h>

#import <EditorLib/DEEditorControllerInterface.h>
#import <EditorLib/DEPatchPickerAction.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPatchType.h>
#import <PatchPickerCore/DEPatchPickerType.h>

@class DEPatchLibraryMain;
@class DEPatchUpgradeController;
@class DEPortModel;
@protocol DEInsertionControllerAdditionalSectionDelegate;
@protocol DEGraphPatchPickerControllerDelegate;
@protocol DELayerPatchPickerControllerDelegate;
@protocol DEPatchPickerSectionSelectionState;

NS_ASSUME_NONNULL_BEGIN

/**
 This is a protocol that different picker implementations can use.
 This interface should be passed around in code vs the actual concrete class
 of a picker.

 The patch picker manages the floating window that allows for insertion into the current document.
 The most obvious insertion is patches/layers but this picker may also  be used to do insertion
 via AI/copilot features or install components on-demand via the component store.

 Note: A lot of the code still uses the term "patch picker" but this controller has expanded
 in scope and so i'm starting to transition to the term "insertion controller" to be a more
 encapsulating name and to also mirror DEInsertionModel, which is a natural output from this controller.
 */
@protocol DEInsertionControllerInterface <NSObject>

/// Returns YES If this controller is currently able to start a new insertion session.
/// Some pickers may prevent insertion from being triggered in order to not lose values/state.
- (BOOL)canBeginInsertion;

- (void)showLayerPickerWithAction:(DEPatchPickerAction)action andSource:(NSString *)source;
- (void)showPatchPickerRelativeToView:(NSView *)relativeToView
                               action:(DEPatchPickerAction)action
                     connectingToPort:(DEPortModel *)port
                              atPoint:(CGPoint)point;
- (BOOL)isKeyWindow;
- (void)detachIfVisible;
- (void)getComponentStoreSearchResults:(NSString *)searchText;

// The patch picker can sometimes be re-opened automatically after insertion.
// In this case we consider it a single session and this method can be called
// to indicate to the patch picker that a new session has started (e.g. picker was closed by user action)
- (void)startNewPatchPickerSession;
// This is exposed so that surfaces using the patch picker can perform logic to see if the picker
// is actually cancelled or closed due to some other event
- (void)trackCancellationOfPickerForAnalytics;

// This can be called to programatically finish insertion and insert the patch currently selected in the picker
- (void)insertTheCurrentPatchBeingInserted;

// Can be used to programatically close the popover from an outside event (e.g. undo/redo)
- (void)close;

// JS Patches are a little special and we want to support hotkeys for them but to do that
// we need to configure the insertion position. This allows us to do this but should only be used
// for very specific cases
- (void)setInsertionPointForJSPatchInsertion:(CGPoint)point;

#pragma mark - Common Properties

@property (nonatomic, readonly, weak) id<DEEditorControllerInterface> editorInterface;
@property (nonatomic, readwrite, copy) NSString *platform;
@property (nonatomic, readwrite, weak) DEPatchUpgradeController *upgradeController;

#pragma mark - Graph Specific Properties

@property (nonatomic, readwrite, weak) id<DEGraphPatchPickerControllerDelegate> graphDelegate;
@property (nonatomic, readonly, assign) CGPoint insertionPoint;
@property (nonatomic, readonly, copy) DEPortModel *portToConnectTo;

#pragma mark - Layer Specific Properties

@property (nonatomic, readwrite, weak) id<DELayerPatchPickerControllerDelegate> layerDelegate;
@property (nonatomic, readonly, strong) NSMenuItem *layerInsertionMenuItem;
@property (nonatomic, readonly, strong) NSMenuItem *alternatingLayerInsertionMenuItem;

#pragma mark - Future Section-based API
// TODO: This API will eventually support everything from the picker
// but for now this only provides communication for additional sections, not the core picker sections
@property (nonatomic, weak) id<DEInsertionControllerAdditionalSectionDelegate> additionalSectionDelegate;

@end

@protocol DEPatchPickerControllerDelegate <NSObject>

- (void)patchPickerController:(id<DEInsertionControllerInterface>)controller
                     didPickMain:(DEPatchLibraryMain *)main
  suggestedInsertedPortToConnect:(nullable NSNumber *)suggestedInsertedPortToConnect
                          action:(DEPatchPickerAction)action
        analyticsExtraDataFields:(NSDictionary<NSString *, id> *)analyticsExtraDataFields;
- (void)patchPickerController:(id<DEInsertionControllerInterface>)controller
     didChooseDeleteComponent:(DEPatchLibraryMain *)main
             withSuccessBlock:(void (^)())onSuccess;

// This can be called from picker sections when they are finished gathering data and are ready to commit insertion.
// All the insertion state should be available from the insertion controller whenever this is triggered.
- (void)patchPickerControllerShouldCommitCurrentInsertionState:(id<DEInsertionControllerInterface>)controller;
@end

@protocol DELayerPatchPickerControllerDelegate <DEPatchPickerControllerDelegate>

- (void)patchPickerController:(id<DEInsertionControllerInterface>)picker
  shouldChooseImageAndInsertPatch:(DEPatchLibraryMain *)main
                      asLiveImage:(BOOL)asLiveImage;
- (void)patchPickerController:(id<DEInsertionControllerInterface>)picker
  shouldChooseVideoAndInsertPatch:(DEPatchLibraryMain *)main
                       asLiveFile:(BOOL)asLiveFile;
- (void)patchPickerController:(id<DEInsertionControllerInterface>)picker
  shouldRunPluginWithPrototype:(NSString *)prototype;
- (NSView *)patchPickerController:(id<DEInsertionControllerInterface>)picker
   viewToUseForPresentingFromView:(nullable NSView *)view;

@end

@protocol DEGraphPatchPickerControllerDelegate <DEPatchPickerControllerDelegate>

- (void)patchPickerController:(id<DEInsertionControllerInterface>)controller
             changedSelectedMain:(nullable DEPatchLibraryMain *)main
               isPatchSuggestion:(BOOL)isPatchSuggestion
                     isReplacing:(BOOL)isReplacing
  suggestedInsertedPortToConnect:(nullable NSNumber *)suggestedInsertedPortToConnect;

- (void)patchPickerControllerDeselectedMain:(id<DEInsertionControllerInterface>)controller;

// Notifies that the picker decided to insert something other than a patch
- (void)patchPickerControllerDidInsertNonPatch;
// This event will always be called whenever the picker is fully closed (not triggered during a tab switch)
- (void)patchPickerControllerCancelled:(id<DEInsertionControllerInterface>)controller;
// Can be used to clean up events after switching tabs, but isn't a signal of cancelling the picker
- (void)patchPickerControllerSwitchedToTab:(DEPatchPickerType)pickerType;
// This will be called after patchPickerControllerSwitchedToTab: if the tab is patches, and provides more context
// to setup for insertion of patches
- (void)patchPickerControllerSwitchedToPatches:(id<DEInsertionControllerInterface>)controller atPoint:(CGPoint)point;
// This version will be called if our current insertionPoint is equal to CGPointZero. This allows our delegate
// a chance to control where new patch insertion should occur. Both of these delegate methods should end up doing
// similar logic, or one should delegate to the other in the impl of the object conforming to the protocol
- (CGPoint)patchPickerControllerSwitchedToPatches:(id<DEInsertionControllerInterface>)controller
                                  relativeToFrame:(CGRect)frame;
- (void)patchPickerControllerInsertDefaultTemplateScript:(id<DEInsertionControllerInterface>)controller
                                            selectedMain:(DEPatchLibraryMain *)main
                                analyticsExtraDataFields:(NSDictionary<NSString *, id> *)analyticsExtraDataFields;
@end

@protocol DEInsertionControllerAdditionalSectionDelegate <NSObject>

// This is the main method that's triggered when an additional section wants to pass data to the surface
// that's currently handling the insertion
- (void)insertionController:(id<DEInsertionControllerInterface>)controller
  didUpdateSelectionStateForAdditionalSection:(id<DEPatchPickerSectionSelectionState>)selectionState;

@end

NS_ASSUME_NONNULL_END
