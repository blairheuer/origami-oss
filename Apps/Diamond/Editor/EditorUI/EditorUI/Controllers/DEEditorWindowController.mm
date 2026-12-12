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

#import "DEEditorWindowController.h"

#import <DEDevice/DEDeviceInfo.h>
#import <EditorLib/DEConnectionsOverlaySurface.h>
#import <EditorLib/DEDocumentController.h>
#import <EditorLib/DEEditorWindowChild.h>
#import <EditorLib/DEModelController.h>
#import <EditorLib/DEResourceManager.h>
#import <EditorLib/DESplitViewController.h>
#import <EditorLib/DEStyle.h>
#import <EditorLib/DEToolbarDisplayMode.h>
#import <EditorUI/DEEditorViewController.h>
#import <OrigamiStyles/NSColor+DEColors.h>
#import <DiamondPreferences/DEPreferences.h>
#import <Utils/DBuildInfo.h>
#import <Utils/DESafeAccess.h>
#import <Utils/NSArray+DAdditions.h>
#import <ViewerEditorLib/DEViewerWindowController.h>

#import "DEEditorToolbarController.h"
#import "DEEditorWindow.h"

static NSString *const DEMainWindowAutosaveName = @"Editor";

#pragma mark - DEEditorWindowController

@interface DEEditorWindowController () <DESplitViewControllerDivideObserver, NSWindowDelegate>

@property (nonatomic, strong) DEEditorToolbarController *toolbarController;
@property (nonatomic, strong) DEEditorViewController *contentViewController;
@property (nonatomic, weak) NSTitlebarAccessoryViewController *versionAccessoryViewController;
@property (nullable, atomic, strong) DEEditorWindow *window;

@end

@implementation DEEditorWindowController
@dynamic contentViewController;
@dynamic window;

- (void)didAddChildWindow:(id<DEEditorWindowChild>)childWindow
{
  [childWindow editorWindowDidResizeToFrame:self.window.frame];
  [childWindow
    editorWindowDidAdjustDividerPosition:[self.contentViewController.splitViewController positionOfDividerAtIndex:1]];
}

- (BOOL)shouldCloseDocument
{
  return YES;
}

- (void)loadWindow
{
  NSUInteger styleMask = NSWindowStyleMaskTitled | NSWindowStyleMaskClosable | NSWindowStyleMaskResizable |
    NSWindowStyleMaskMiniaturizable | NSWindowStyleMaskFullSizeContentView;
  DEEditorWindow *w = [[DEEditorWindow alloc] initWithContentRect:CGRectZero
                                                        styleMask:styleMask
                                                          backing:NSBackingStoreBuffered
                                                            defer:NO];
  w.minSize = DEMinimumEditorWindowSize;
  w.maxSize = CGSizeMake(HUGE_VALF, HUGE_VALF);
  w.restorable = YES;
  w.identifier = DEMainWindowAutosaveName;
  w.acceptsMouseMovedEvents = YES;
  w.collectionBehavior = NSWindowCollectionBehaviorFullScreenPrimary;

  // Force old style until we are ready to support it.
  w.toolbarStyle = NSWindowToolbarStyleUnified;

  self.window = w;
}

- (void)windowDidLoad
{
  // Setup our floating overlay
  _overlayConnectionsSurface = [[DEConnectionsOverlaySurface alloc] initWithParentWindow:self.window];
  [_overlayConnectionsSurface install];

  // Setup our main editor
  DEDocument *document = DESafeCastToClass(self.document, DEDocument);
  DEEditorViewController *editorInterface = [[DEEditorViewController alloc] initWithDocument:document];
  DEEditorWindow *window = self.window;
  window.contentViewController = editorInterface;

  // adjust window size (for non-standard aspect ratios like ultrawides)
  NSRect screenSize = [[NSScreen mainScreen] frame];

  double aspectRatio = screenSize.size.width / screenSize.size.height;
  double defaultRatio = 16.0 / 9.0;
  if (aspectRatio > defaultRatio) { // this ensures 16:10 and 16:9 screens don't have their default window size adjusted
    double height = window.frame.size.height;
    [window setFrame:CGRectMake(0, 0, height * 1.8, height) display:YES];
  }
  [window center];

  // Setup our toolbar
  _toolbarController = [[DEEditorToolbarController alloc] initWithEditorInterface:editorInterface
                                                                           editor:editorInterface.editor];
  window.toolbar = _toolbarController.toolbar;

  // Setup delegate
  window.delegate = self;

  [[[NSWorkspace sharedWorkspace] notificationCenter] addObserver:self
                                                         selector:@selector(activeSpaceDidChange:)
                                                             name:NSWorkspaceActiveSpaceDidChangeNotification
                                                           object:nil];
}

- (void)notifySplitViewSizeChanged
{
  for (id<DEEditorWindowChild> child in [self.window editorWindowChildren]) {
    DEViewerWindowController *viewer = DESafeCastToClass(child, DEViewerWindowController);
    if (viewer) {
      [child editorWindowDidAdjustDividerPosition:0];
    }
  }
}

- (NSResponder *)firstResponderWillChange:(NSResponder *)responder
{
  return [self.contentViewController firstResponderWillChange:responder];
}

- (nullable DEDeviceInfo *)deviceInfo
{
  return self.contentViewController.device;
}

#pragma mark - DEDocumentDelegate

- (void)documentHasFinishedLoading
{
  [self.contentViewController documentHasFinishedLoading];
  if (DEEditorViewController *viewController =
        DESafeCastToClass(self.window.contentViewController, DEEditorViewController)) {
    [viewController titlebarStyleChanged:_toolbarController.toolbar.displayMode == NSToolbarDisplayModeIconAndLabel];
  }
}

#pragma mark - Show/Hide Interface

- (BOOL)validateUserInterfaceItem:(id<NSValidatedUserInterfaceItem>)item
{
  SEL action = item.action;
  NSMenuItem *menuItem = DESafeCastToClass(item, NSMenuItem);

  if (action == @selector(toggleInterface:)) {
    if (self.contentViewController.interfaceHidden) {
      menuItem.title = NSLocalizedString(@"Show Interface", nil);
    } else {
      menuItem.title = NSLocalizedString(@"Hide Interface", nil);
    }
  } else if (action == @selector(changeToolbarIconStyle:)) {
    if (menuItem.tag != 1 && menuItem.tag != 2) {
      // should never get here, since the only allowed options are Icon and Text and Icon Only
      return NO;
    }
    DEToolbarDisplayMode displayMode = static_cast<DEToolbarDisplayMode>(menuItem.tag);
    [menuItem setState:(displayMode == toolbarDisplayModeToDE(_toolbarController.toolbar.displayMode))];
  }
  return YES;
}

- (void)toggleInterface:(id)sender
{
  // Allow this shortcut to stop recording as well
  if (self.contentViewController.isRecording) {
    [self.contentViewController stopRecording];
    return;
  }

  self.contentViewController.interfaceHidden = !self.contentViewController.interfaceHidden;

  const BOOL hidden = self.contentViewController.interfaceHidden;
  self.window.interfaceHidden = hidden;
  self.window.toolbar.visible = !hidden;
}

- (IBAction)changeToolbarIconStyle:(id)sender
{
  NSMenuItem *menuItem = DESafeCastToClass(sender, NSMenuItem);
  if (menuItem.tag != 1 && menuItem.tag != 2) {
    // should never get here, since the only allowed options are Icon and Text and Icon Only
    return;
  }
  DEToolbarDisplayMode displayMode = static_cast<DEToolbarDisplayMode>(menuItem.tag);

  [menuItem setState:(displayMode == toolbarDisplayModeToDE(_toolbarController.toolbar.displayMode))];
  _toolbarController.toolbar.displayMode = toolbarDisplayModeToNS(displayMode);
  [_toolbarController reloadHelpToolbarItem];
  DEPreferences.toolbarDisplayMode = displayMode;

  if (DEEditorViewController *viewController =
        DESafeCastToClass(self.window.contentViewController, DEEditorViewController)) {
    [viewController titlebarStyleChanged:menuItem.tag == 1];
  }
}

#pragma mark - DESplitViewControllerObserver

- (void)splitViewController:(DESplitViewController *)controller
             dividerAtIndex:(NSUInteger)index
            updatedPosition:(CGFloat)position
{
  for (id<DEEditorWindowChild> child in [self.window editorWindowChildren]) {
    [child editorWindowDidAdjustDividerPosition:position];
  }
}

#pragma mark - NSWindowDelegate

- (void)windowDidResize:(NSNotification *)notification
{
  for (id<DEEditorWindowChild> child in [self.window editorWindowChildren]) {
    [child editorWindowDidResizeToFrame:self.window.frame];
  }
}

- (void)windowWillMove:(NSNotification *)notification
{
  for (id<DEEditorWindowChild> child in [self.window editorWindowChildren]) {
    [child editorWindowWillBeginMoving];
  }
}

- (void)windowDidMove:(NSNotification *)notification
{
  for (id<DEEditorWindowChild> child in [self.window editorWindowChildren]) {
    [child editorWindowDidMove];
  }
}

- (void)windowDidBecomeMain:(NSNotification *)notification
{
  [self.contentViewController becameMainEditor];
  [self _updateVisibleState];
  DEDocument *document = DESafeCastToClass(self.document, DEDocument);
  [DEDocumentController sharedDocumentController].lastUsedDeviceKey = document.modelController.device.key;
}

- (void)windowDidResignMain:(NSNotification *)notification
{
  [self.contentViewController resignMainEditor];
  [self _updateVisibleState];
}

- (void)windowWillClose:(NSNotification *)notification
{
  NSWindow *window = DESafeCastToClass(notification.object, NSWindow);
  window.delegate = nil;


  [self.contentViewController documentWillClose];
  self.contentViewController = nil;
}

- (void)windowDidChangeOcclusionState:(NSNotification *)notification
{
  // Called when window is no longer visible, such as when fullscreened and swiped away.
  [self _updateVisibleState];
}

- (void)activeSpaceDidChange:(NSNotification *)notification
{
  // Called when the Space changes. When switching between fullscreen apps this is the notification we get
  [self _updateVisibleState];
}

// Computes current paused state based window status and passes to content view controller.
- (void)_updateVisibleState
{
  BOOL isFullscreen = ([self.window styleMask] & NSWindowStyleMaskFullScreen) == NSWindowStyleMaskFullScreen;
  BOOL editorWindowVisible = NO;
  if (self.window.isMainWindow || isFullscreen) {
    BOOL nonOccluded = (self.window.occlusionState & NSWindowOcclusionStateVisible) == NSWindowOcclusionStateVisible;
    editorWindowVisible =
      self.window.isVisible && nonOccluded && self.window.isOnActiveSpace && !self.window.isMiniaturized;
  }

  self.contentViewController.editorWindowIsVisible = editorWindowVisible;
}

#pragma mark - Titlebar Version

- (void)_addVersionAccessoryView
{
  NSTitlebarAccessoryViewController *versionAccessoryViewController = [NSTitlebarAccessoryViewController new];
  versionAccessoryViewController.layoutAttribute = NSLayoutAttributeRight;

  NSTextField *versionAccessoryView =
    [NSTextField labelWithAttributedString:DBuildInfo.buildInfoWithSandboxModeAttributedString];
  versionAccessoryView.bezeled = NO;
  versionAccessoryView.editable = NO;
  versionAccessoryView.selectable = NO;
  versionAccessoryView.drawsBackground = NO;
  versionAccessoryView.textColor = [NSColor deTextTertiary];
  versionAccessoryView.toolTip = [DBuildInfo buildInfoTooltipStringWithSandbox:YES];

  DEView *versionContainerView = [[DEView alloc] initWithFrame:versionAccessoryView.frame];
  [versionContainerView addSubview:versionAccessoryView];

  CGRect frameRect = versionAccessoryView.frame;
  frameRect.origin.y += 2;
  versionAccessoryView.frame = frameRect;

  versionAccessoryViewController.view = versionContainerView;

  [self.window addTitlebarAccessoryViewController:versionAccessoryViewController];
  self.versionAccessoryViewController = versionAccessoryViewController;
}

@end
