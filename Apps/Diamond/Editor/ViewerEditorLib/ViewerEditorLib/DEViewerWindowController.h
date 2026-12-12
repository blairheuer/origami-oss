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

#import <DesktopUIUtils/DEWindowControllerBase.h>
#import <EditorLib/DEEditorControllerInterface.h>
#import <Utils/DDefines.h>

#import "DEViewerWindowToolbarController.h"

@class DEDeviceInfo;
@class DEEngineBridge;
@class DEViewerController;
@class DRRendererInfo;
@class DEPatchIndexPathModel;

@protocol DEViewerWindowControllerDelegate;

@interface DEViewerWindowController : DEWindowControllerBase

D_INIT_AND_NEW_UNAVAILABLE

// The viewer isn't considered an editor surface as it doesn't need all the same logic
// But we pass in the editor to allow for things like restarting prototype, adding resources etc.
- (instancetype)initWithEditorInterface:(id<DEEditorControllerInterface>)editor
                           engineBridge:(DEEngineBridge *)engineBridge
                          initialDevice:(DEDeviceInfo *)device
                     initialDeviceColor:(NSString *)deviceColor NS_DESIGNATED_INITIALIZER;
D_INIT_WITH_CODER_UNAVAILABLE
- (nonnull instancetype)initWithWindow:(nullable NSWindow *)window NS_UNAVAILABLE;

@property (nonatomic, readonly) CGSize viewerSize;
@property (nonatomic, assign) BOOL viewerExpanded;
@property (nonatomic, readonly) BOOL currentlyDocked;
@property (nonatomic, readonly) BOOL isOpen;
@property (nonatomic, assign) BOOL fullscreenViewer;
@property (nonatomic, assign) BOOL interfaceHidden;

@property (nonatomic, weak) id<DEViewerWindowControllerDelegate> delegate;

// Be good to eventually get rid of this or make this the path to set things. There's a bit of a disconnect between window/view controller
@property (nonatomic, readonly) DEViewerController *viewerController;

// These will be set by the root editor controller
@property (nonatomic, copy) DEDeviceInfo *device;
@property (nonatomic, copy) NSString *deviceColor;
@property (nonatomic, copy) DRRendererInfo *rendererInfo;

- (void)setHoveredLayers:(nullable NSArray<NSNumber *> *)hoveredLayers;
- (void)setTopObservedInstancePath:(nullable DEPatchIndexPathModel *)topObservedInstancePath;

// Syncs our recording state with that of DEViewerController
- (void)updateRecordingState;

- (void)recordStopOrCancelRequested;

- (BOOL)deviceShouldSizeToWindow;

- (void)viewerDidUpdateAppearance;

- (void)viewerDidUpdateFloatingHostContainerBounds;

- (void)startAnimatingViewerFrameChanges;

- (void)showViewerWindow;

- (void)willRestart;

- (void)orderOut;

@end

@protocol DEViewerWindowControllerDelegate <DEViewerWindowToolbarControllerResponder>

- (void)viewerWindowController:(DEViewerWindowController *)controller didResizeToSize:(CGSize)size;
- (NSWindow *)viewerWindowParentWindow;
- (CGRect)floatingViewerDockableBounds;
- (void)viewerWindowControllerDidCloseWindow:(DEViewerWindowController *)controller;
- (void)viewerWindowControllerDidOpenWindow:(DEViewerWindowController *)controller;
- (void)viewerWindowUpdatedVisibleState:(BOOL)viewerIsVisible;

@end
