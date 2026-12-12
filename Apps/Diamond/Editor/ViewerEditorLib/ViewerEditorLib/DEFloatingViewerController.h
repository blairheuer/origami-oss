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

#import <Cocoa/Cocoa.h>
#import <EditorLib/DEEditorSurfaceViewController.h>
#import <EditorLib/DEViewerWindowInfoProvider.h>

NS_ASSUME_NONNULL_BEGIN

@class DEViewerController;
@class DEViewerWindowController;

@protocol DEFloatingViewerControllerDelegate;

// This sits above the layers/canvas/patch editor in the responder chain
// so that keyboard shortcuts for the viewer work regardless of key window
@interface DEFloatingViewerController : DEEditorSurfaceViewController <DEViewerWindowInfoProvider>

// These are used right now by editor controller so expose them as read only
@property (nonatomic, readonly, weak) DEViewerController *viewerController;
@property (nonatomic, readonly, strong) DEViewerWindowController *windowController;

// Delegate to get information back from the editor
@property (nonatomic, weak) id<DEFloatingViewerControllerDelegate> delegate;

- (void)showViewerWindow;
- (void)toggleViewerWindow;
- (void)invalidateFloatingViewerContainerBounds;
/// An image of what the Viewer shows, as the screen composites it. Calls `completion` on the main thread.
- (void)previewImageWithScale:(CGFloat)scale completion:(void (^)(NSImage *_Nullable image))completion;

@property (nonatomic, weak) NSToolbarItem *toolbarMenuItem;

@end

@protocol DEFloatingViewerControllerDelegate <NSObject>
/**
 Return the view that will act as the container for the floating viewer

 @param controller The floating viewer controller
 @return A view that will act as the host view to dock the floating viewer inside
 */
- (NSView *)floatingViewerControllerHostViewForFloatingViewer:(DEFloatingViewerController *)controller;

/**
 This method can be used to add insets to the dockable bounds of the host view.
 This method should return size/origin relative to the host view passed in (e.g. return view.bounds for NO padding)

 To add padding you could return something like CGRectInset(view.bounds, 10, 10);

 @param controller The floating viewer controller
 @param view The host view, as returned by -floatingViewerControllerHostViewForFloatingViewer
 @return The bounds to use as the docking edges, in terms of the views coordinate space
 */
- (CGRect)floatingViewerController:(DEFloatingViewerController *)controller dockableBoundsForHostView:(NSView *)view;

/**
 This method notifies the receiver when the floating viewer has been opened.
**/
- (void)floatingViewerControllerDidOpen:(DEFloatingViewerController *)controller;

/**
 This method notifies the receiver when the floating viewer has been closed.
 **/
- (void)floatingViewerControllerDidClose:(DEFloatingViewerController *)controller;

/**
 This is fired when something might have opened, closed, hidden, shown, occluded, or backgrounded the Viewer.
**/
- (void)floatingViewerControllerDidUpdateVisibleStatus:(BOOL)viewerIsVisible;

@end

NS_ASSUME_NONNULL_END
