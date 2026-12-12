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

#import "DEFloatingViewerController.h"

#import <Common/DCameraConstants.h>
#import <DEDevice/DEDeviceInfo.h>
#import <DEReportObjC/DEReportObjC.h>
#import <DEView/DESafeAreaObserver.h>
#import <DEView/DEView.h>
#import <DesktopUIUtils/NSImage+Color.h>
#import <DesktopUIUtils/NSWindow+DEAdditions.h>
#import <EditorLib/DEEditorHotkeyHandler.h>
#import <EditorLib/DEEditorShortcutRouter.h>
#import <EditorLib/DEPatchBackStack.h>
#import <EngineBridge/DEEngineBridge.h>
#import <Log/DLog.h>
#import <OrigamiStyles/NSColor+DEColors.h>
#import <DiamondPreferences/DEPreferences.h>
#import <RendererBase/DRImage.h>
#import <Utils/CGGeometry+DAdditions.h>
#import <Utils/DESafeAccess.h>
#import <Utils/NSEvent+DAdditions.h>

#import "DEViewerController.h"
#import "DEViewerWindowController.h"
#import "DEViewerWindowToolbarController.h"

static NSString *const kDEOrigamiScreenshotStartingName = @"Origami-Studio Screenshot";
static NSString *const kDEScreenshotStringDateFormatter = @"yyyy-MM-dd HH.mm.ss";

@interface DEFloatingViewerController () <DEViewerWindowToolbarControllerResponder,
                                          DEEditorHotkeyHandler,
                                          DEViewerWindowControllerDelegate,
                                          DEPatchBackStackObserver> {
  DEViewerController *_viewerController;
  diamond::engine::DeviceAppearance _selectedAppearance;

  DESafeAreaObserver *_safeAreaObserver;
  NSEdgeInsets _safeAreaInsets;
}
@end

static void _saveImage(DRImage *_Nullable image, NSURL *location)
{
  NSError *error = nil;
  if (!image || ![image saveToURL:location error:&error]) {
    DECReportMustFix(@"Screenshot could not be saved: %@", error);
  }
}

@implementation DEFloatingViewerController

- (void)loadView
{
  self.view = [[DEView alloc] initWithFrame:{.size = {500, 500}}];
}

- (void)viewDidLoad
{
  [super viewDidLoad];

  [self.shortcutRouter addHandlerForHotkeys:self];

  if (@available(macOS 26.0, *)) {
    auto __weak weakSelf = self;
    _safeAreaObserver = [[DESafeAreaObserver alloc] initWithChangedCallback:^(NSEdgeInsets newSafeAreaInsets) {
      if (auto strongSelf = weakSelf) {
        strongSelf->_safeAreaInsets = newSafeAreaInsets;
        [strongSelf invalidateFloatingViewerContainerBounds];
      }
    }];
    _safeAreaObserver.enabled = YES;
  }
}

- (void)documentIsReadyForInteraction
{
  [super documentIsReadyForInteraction];

  // Observe patch back stack and sync current items.
  [self.patchBackStack addObserver:self];
  [_windowController setTopObservedInstancePath:self.patchBackStack.topObservedInstancePath];
}

- (void)documentWillClose
{
  [super documentWillClose];
  [self.patchBackStack removeObserver:self];
  [self.viewerController invalidate];
  [_windowController.window close];
}

- (void)_addFloatingViewerChildWindow
{
  [self.view.window addChildWindow:_windowController.window ordered:NSWindowAbove];
}

- (void)deviceDidChange:(DEDeviceInfo *)device from:(DEDeviceInfo *)oldValue
{
  _windowController.device = device;
}

- (void)deviceColorDidChange:(NSString *)deviceColor from:(NSString *)oldValue
{
  _windowController.deviceColor = deviceColor;
}

- (void)setHoveredLayers:(nullable NSArray<NSNumber *> *)hoveredLayers
{
  [_windowController setHoveredLayers:hoveredLayers];
}

- (void)interfaceHiddenDidChange:(BOOL)interfaceHidden from:(BOOL)oldValue
{
  _windowController.interfaceHidden = interfaceHidden;
}

- (DEViewerController *)viewerController
{
  return _windowController.viewerController;
}

- (void)showViewerWindow
{
  // If we haven't created our window controller we should do that now
  if (!_windowController) {
    _windowController = [[DEViewerWindowController alloc] initWithEditorInterface:self.editorInterface
                                                                     engineBridge:self.document.engineBridge
                                                                    initialDevice:self.device
                                                               initialDeviceColor:self.deviceColor];
    _windowController.delegate = self;
    _windowController.window.level = NSFloatingWindowLevel;
    [self.document addWindowController:_windowController];

    // The viewer should never close the document
    _windowController.shouldCloseDocument = NO;
    // Allow document based events to bubble up to us
    _windowController.nextResponder = self;

    // Make sure our viewer starts as a child window
    [self _addFloatingViewerChildWindow];
  }

  [_windowController showViewerWindow];
  [self updateToolbarMenuItemState];
}

- (void)toggleViewerWindow
{
  if (_windowController.window.isVisible) {
    [_windowController orderOut];
  } else {
    [self showViewerWindow];
  }
}

- (void)invalidateFloatingViewerContainerBounds
{
  [_windowController viewerDidUpdateFloatingHostContainerBounds];
}

#pragma mark - DEViewerWindowToolbarControllerResponder

- (void)viewerRestart:(id)sender
{
  [_windowController willRestart];
  [self.document.engineBridge restartEngine:NULL];
  [self.viewerController restart];
}

- (void)viewerBeginRecordScreen:(id)sender
{
  [self.viewerController recordClicked:sender];
}

- (void)viewerEndRecordScreen:(id)sender
{
  [self.viewerController recordStopOrCancelRequested];
}

- (void)viewerToggleDeviceFrame:(id)sender
{
  self.viewerController.showDevice = !self.viewerController.showDevice;
}

- (void)viewerToggleDeviceHand:(id)sender
{
  [self.viewerController cycleDeviceHand];
}

- (void)viewerFlipDeviceHand:(id)sender
{
  [self.viewerController flipDeviceHand];
}

- (void)viewerMinimizeViewer:(id)sender
{
  _windowController.viewerExpanded = NO;
}

- (void)viewerFullscreenViewer:(id)sender
{
  _windowController.fullscreenViewer = !_windowController.fullscreenViewer;
}

- (void)viewerToggleOneToOneViewer:(id)sender
{
  self.viewerController.scale1x = !self.viewerController.scale1x;
}

- (void)viewerEnableSoftKeyboard:(id)sender
{
  self.viewerController.softKeyboardEnabled = !self.viewerController.softKeyboardEnabled;
}

- (void)viewerToggleSlowAnimations:(id)sender
{
  self.viewerController.slowAnimationsEnabled = !self.viewerController.slowAnimationsEnabled;
}

- (void)_saveViewerScreenshot:(NSURL *)location scale:(CGFloat)scale
{
  [self.viewerController compositedImageWithScale:scale
                                       completion:^(DRImage *_Nullable image) {
                                         _saveImage(image, location);
                                       }];
}

- (void)previewImageWithScale:(CGFloat)scale completion:(void (^)(NSImage *_Nullable image))completion
{
  [self.viewerController
    compositedImageWithScale:scale
                  completion:^(DRImage *_Nullable image) {
                    CGImageRef const cgImage = image.CGImage;
                    DESafeCallBlock(completion,
                                    cgImage ? [[NSImage alloc] initWithCGImage:cgImage size:image.size] : nil);
                  }];
}

- (void)_saveScreenshotWithUserSelectingLocation
{
  NSSavePanel *savePanel = [NSSavePanel savePanel];
  savePanel.canCreateDirectories = YES;
  savePanel.allowedFileTypes = @[ @"png" ];
  savePanel.allowsOtherFileTypes = NO;
  savePanel.extensionHidden = YES;
  savePanel.nameFieldStringValue = NSLocalizedString(@"Take Screenshot\u2026", nil);

  CGFloat naturalDeviceResolution = self.viewerController.device.screenScale;

  NSButton *retinaButton = [NSButton new];
  [retinaButton setButtonType:NSButtonTypeSwitch];
  retinaButton.title = [NSString stringWithFormat:@"%.0fx Resolution", naturalDeviceResolution];
  retinaButton.state = NSControlStateValueOn;
  [retinaButton sizeToFit];
  [savePanel setAccessoryView:retinaButton];

  [savePanel setNameFieldStringValue:[NSString stringWithFormat:@"%@.png", kDEOrigamiScreenshotStartingName]];

  [savePanel beginWithCompletionHandler:^(NSInteger result) {
    if (result == NSModalResponseOK) {
      NSButton *button = (NSButton *)[savePanel accessoryView];
      CGFloat scale = (button.state == NSControlStateValueOn ? naturalDeviceResolution : 1.0);
      [self _saveViewerScreenshot:savePanel.URL scale:scale];
    }
  }];
}

- (void)_saveScreenshotDirectlyToDesktop
{
  NSDateFormatter *dateFormat = [NSDateFormatter new];
  [dateFormat setDateFormat:kDEScreenshotStringDateFormatter];

  NSArray<NSString *> *paths = NSSearchPathForDirectoriesInDomains(NSDesktopDirectory, NSUserDomainMask, YES);
  NSString *desktopPath = [paths objectAtIndex:0];
  NSString *filePath = [desktopPath stringByAppendingFormat:@"/%@ - %@.png",
                                                            kDEOrigamiScreenshotStartingName,
                                                            [dateFormat stringFromDate:[NSDate date]]];

  [self _saveViewerScreenshot:[NSURL fileURLWithPath:filePath] scale:self.viewerController.device.screenScale];
}

- (void)viewerTakeSnapshot:(id)sender
{
  if (NSApp.currentEvent.optionIsDown) {
    [self _saveScreenshotWithUserSelectingLocation];
  } else {
    [self _saveScreenshotDirectlyToDesktop];
  }
}

- (void)viewerEnableInterfaceOrientation:(id)sender
{
  [self.viewerController enableInterfaceOrientation];
}

- (void)viewerRotateDeviceRight:(id)sender
{
  [self.viewerController rotateDeviceInClockwiseDirection:YES];
}

- (void)viewerRotateDeviceLeft:(id)sender
{
  [self.viewerController rotateDeviceInClockwiseDirection:NO];
}

- (void)viewerLightAppearance:(id)sender
{
  _selectedAppearance = diamond::engine::DeviceAppearance::Light;
  [self.viewerController setDeviceAppearance:diamond::engine::DeviceAppearance::Light];
}

- (void)viewerDarkAppearance:(id)sender
{
  _selectedAppearance = diamond::engine::DeviceAppearance::Dark;
  [self.viewerController setDeviceAppearance:diamond::engine::DeviceAppearance::Dark];
}

static NSString *_Nullable DESafeDeviceIdFromMenu(id sender)
{
  NSMenuItem *menuItem = DESafeCastToClass(sender, NSMenuItem);
  if (!menuItem) {
    return nil;
  }

  return DESafeString(menuItem.representedObject);
}

- (void)viewerFrontCameraDeviceSelected:(id)sender
{
  if (NSString *deviceID = DESafeDeviceIdFromMenu(sender)) {
    DEPreferences.viewerFrontCameraDevice = deviceID;
    [[NSNotificationCenter defaultCenter] postNotificationName:DFrontCameraHasChangedNotification object:deviceID];
  }
}

- (void)viewerRearCameraDeviceSelected:(id)sender
{
  if (NSString *deviceID = DESafeDeviceIdFromMenu(sender)) {
    DEPreferences.viewerRearCameraDevice = deviceID;
    [[NSNotificationCenter defaultCenter] postNotificationName:DRearCameraHasChangedNotification object:deviceID];
  }
}

#pragma mark - Menu Items

- (BOOL)validateUserInterfaceItem:(id<NSValidatedUserInterfaceItem>)item
{
  SEL action = item.action;
  NSMenuItem *menuItem = [(id<NSObject>)item respondsToSelector:@selector(setState:)] ? (NSMenuItem *)item : nil;

  BOOL canChangeViewerExpandedStatus = _windowController.currentlyDocked && !_windowController.window.isFullscreen;
  const BOOL lightAppearance = _selectedAppearance != diamond::engine::DeviceAppearance::Dark;
  const BOOL appearanceAvailable = !self.viewerController.remoteDeviceDrivingFrames;

  if (action == @selector(changeTouchPointVisibility:)) {
    [menuItem setState:(self.viewerController.touchPointVisibility == menuItem.tag)];
    return YES;
  } else if (action == @selector(toggleViewerScaleTouchHintWithForce:)) {
    [menuItem setState:self.viewerController.scaleTouchHintWithForce];
    return YES;
  } else if (action == @selector(viewerToggleDeviceFrame:)) {
    return !self.device.viewerWindowNative && !self.viewerController.recordingMode;
  } else if (action == @selector(viewerToggleDeviceHand:)) {
    return self.viewerController.canShowHands;
  } else if (action == @selector(viewerFlipDeviceHand:)) {
    return self.viewerController.showHand;
  } else if (action == @selector(toggleExpandedViewer:)) {
    if (_windowController.viewerExpanded) {
      menuItem.title = NSLocalizedString(@"Minimize Viewer", nil);
    } else {
      menuItem.title = NSLocalizedString(@"Expand Viewer", nil);
    }
    return canChangeViewerExpandedStatus;
  } else if (action == @selector(viewerToggleOneToOneViewer:)) {
    menuItem.state = self.viewerController.scale1x;
  } else if (action == @selector(viewerFullscreenViewer:)) {
    if (_windowController.window.isFullscreen) {
      menuItem.title = NSLocalizedString(@"Exit Fullscreen Viewer", nil);
    } else {
      menuItem.title = NSLocalizedString(@"Fullscreen Viewer", nil);
    }
  } else if (action == @selector(viewerMinimizeViewer:)) {
    return canChangeViewerExpandedStatus;
  } else if (action == @selector(viewerRotateDeviceLeft:) || action == @selector(viewerRotateDeviceRight:)) {
    return self.viewerController.canRotateDevice;
  } else if (action == @selector(viewerEnableInterfaceOrientation:)) {
    return self.viewerController.deviceSupportsRotation;
  } else if (action == @selector(viewerTakeSnapshot:)) {
    return _windowController.isOpen;
  } else if (action == @selector(viewerToggleSlowAnimations:)) {
    [menuItem setState:self.viewerController.slowAnimationsEnabled];
    return YES;
  } else if (action == @selector(viewerEnableSoftKeyboard:)) {
    [menuItem setState:self.viewerController.softKeyboardEnabled];
    return YES;
  } else if (action == @selector(viewerLightAppearance:)) {
    [menuItem setState:lightAppearance && appearanceAvailable];
    return appearanceAvailable;
  } else if (action == @selector(viewerDarkAppearance:)) {
    [menuItem setState:!lightAppearance && appearanceAvailable];
    return appearanceAvailable;
  } else if (action == @selector(viewerFrontCameraDeviceSelected:) ||
             action == @selector(viewerRearCameraDeviceSelected:)) {
    NSString *menuDeviceIdentifier = DESafeString(menuItem.representedObject);
    NSString *preference = (action == @selector(viewerFrontCameraDeviceSelected:))
      ? DEPreferences.viewerFrontCameraDevice
      : DEPreferences.viewerRearCameraDevice;
    if (nil == preference) {
      AVCaptureDevice *defaultDevice = [AVCaptureDevice defaultDeviceWithMediaType:AVMediaTypeVideo];
      [menuItem setState:[defaultDevice.uniqueID isEqualToString:menuDeviceIdentifier]];
    } else {
      [menuItem setState:[preference isEqualToString:menuDeviceIdentifier]];
    }
  }

  return YES;
}

- (void)toggleExpandedViewer:(id)sender
{
  _windowController.viewerExpanded = !_windowController.viewerExpanded;
}

- (void)toggleViewerScaleTouchHintWithForce:(id)sender
{
  self.viewerController.scaleTouchHintWithForce = !self.viewerController.scaleTouchHintWithForce;
}

- (IBAction)changeTouchPointVisibility:(NSMenuItem *)sender
{
  DETouchPointVisibility touchPointVisibility = (DETouchPointVisibility)sender.tag;
  self.viewerController.touchPointVisibility = touchPointVisibility;
  DEPreferences.touchPointVisibility = touchPointVisibility;
}

#pragma mark - DEEditorHotkeyHandler

- (BOOL)handleSpecialHotkeyWithEvent:(NSEvent *)e
{
  if (self.focus.responder != DEEditorResponderPatchEditor) {
    if ([e.characters isEqualToString:@"\u02D9"]) { // Option + H
      [self viewerToggleDeviceHand:self];
      return YES;
    } else if ([e.characters isEqualToString:@"\u2202"]) { // Option + D
      [self viewerToggleDeviceFrame:self];
      return YES;
    }
  }

  // If we are the responder then return YES here so that we don't insert patches or do other shortcuts
  // when trying to use the keyboard patch
  return self.focus.responder == DEEditorResponderViewer;
}

- (BOOL)handleReleaseSpecialHotkeyWithEvent:(NSEvent *)e
{
  return NO;
}

- (BOOL)handleHotkey:(NSString *)hotkey withEvent:(NSEvent *)event
{
  return NO;
}

#pragma mark - DEViewerControllerWindowDelegate

- (NSWindow *)viewerWindowParentWindow
{
  return self.view.window;
}

- (CGRect)floatingViewerDockableBounds
{
  if (self.interfaceHidden) {
    const CGRect bounds = self.view.window.contentView.bounds;
    if (self.view.window.isFullscreen) {
      return bounds;
    }
    return CGRectMake(bounds.origin.x, bounds.origin.y, bounds.size.width, bounds.size.height - 25);
  }

  NSView *hostView = [self.delegate floatingViewerControllerHostViewForFloatingViewer:self];
  DEReportMustFixIfNil(hostView, @"Expected a view instance here!");

  CGRect bounds = [self.delegate floatingViewerController:self dockableBoundsForHostView:hostView];

  // On Tahoe+ We want to inset by the safe areas in the horizontal direction
  if (@available(macOS 26.0, *)) {
    bounds.origin.x += _safeAreaInsets.left;
    bounds.origin.y += _safeAreaInsets.top;
    bounds.size.width -= (_safeAreaInsets.left + _safeAreaInsets.right);
    bounds.size.height -= (_safeAreaInsets.top + _safeAreaInsets.bottom);
  }

  return [hostView.superview convertRect:{.origin = hostView.frame.origin + bounds.origin,
                                          .size = CGSizeMake(bounds.size.width, bounds.size.height - 52)}
                                  toView:nil];
}

- (void)viewerWindowController:(DEViewerWindowController *)controller didResizeToSize:(CGSize)size
{
  if (controller.deviceShouldSizeToWindow) {
    [self.editorInterface updateViewerScreenSize:size];
  }
}

- (void)viewerWindowControllerDidCloseWindow:(DEViewerWindowController *)controller
{
  [self updateToolbarMenuItemState];
}

- (void)viewerWindowControllerDidOpenWindow:(DEViewerWindowController *)controller
{
  [self.delegate floatingViewerControllerDidOpen:self];
}

- (void)viewerWindowUpdatedVisibleState:(BOOL)viewerIsVisible
{
  [self.delegate floatingViewerControllerDidUpdateVisibleStatus:viewerIsVisible];
}

#pragma mark - Viewer Window

- (NSWindow *)viewerWindow
{
  return _windowController.window;
}

- (BOOL)viewerIsDocked
{
  return _windowController.currentlyDocked;
}

- (DEEditorSurfaceType)surfaceType
{
  return DEEditorSurfaceTypeFloatingView;
}

#pragma mark - Toolbar item

- (void)setToolbarMenuItem:(NSToolbarItem *)toolbarMenuItem
{
  _toolbarMenuItem = toolbarMenuItem;
  [self updateToolbarMenuItemState];
}

- (void)updateToolbarMenuItemState
{
  NSImage *image = [NSImage imageNamed:@"tool_viewer"];
  [image setTemplate:YES];
  ((NSButton *)_toolbarMenuItem.view).image =
    (_windowController.window.isVisible ? [image tintWithColor:[NSColor fbeAccentColor]] : image);
}

#pragma mark - DEPatchBackStackObserver

- (void)patchBackStackUpdated:(DEPatchBackStack *)stack
{
  [_windowController setTopObservedInstancePath:self.patchBackStack.topObservedInstancePath];
}

@end
