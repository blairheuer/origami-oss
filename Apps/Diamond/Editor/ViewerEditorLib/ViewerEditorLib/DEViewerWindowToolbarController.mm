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

#import "DEViewerWindowToolbarController.h"

#import <AVFoundation/AVFoundation.h>

#import <Common/DCameraConstants.h>
#import <DEReportObjC/DEReportObjC.h>
#import <EditorLib/DEStyle.h>
#import <EditorUtils/NSBundle+ImageLoading.h>
#import <Utils/DSetterDefines.h>

static NSString *const kDEViewToolbarItemRestart = @"Restart";
static NSString *const kDEViewToolbarItemRecordStart = @"RecordStart";
static NSString *const kDEViewToolbarItemRecordStop = @"RecordStop";
static NSString *const kDEViewToolbarItemSettings = @"Settings";

@interface DEViewerWindowToolbarController () <NSToolbarDelegate> {
}
@end

@implementation DEViewerWindowToolbarController {
  NSMenuItem *_frontCameraMenuItem;
  NSMenuItem *_rearCameraMenuItem;
}

- (instancetype)init
{
  self = [super init];
  if (!self) {
    return nil;
  }

  _toolbar = [[NSToolbar alloc] initWithIdentifier:@"DEViewerToolbar"];
  _toolbar.displayMode = NSToolbarDisplayModeIconOnly;
  _toolbar.delegate = self;
  _toolbar.showsBaselineSeparator = NO;

  [[NSNotificationCenter defaultCenter] addObserver:self
                                           selector:@selector(_cameraMenuChanged:)
                                               name:AVCaptureDeviceWasConnectedNotification
                                             object:nil];
  [[NSNotificationCenter defaultCenter] addObserver:self
                                           selector:@selector(_cameraMenuChanged:)
                                               name:AVCaptureDeviceWasDisconnectedNotification
                                             object:nil];

  return self;
}

- (void)dealloc
{
  [[NSNotificationCenter defaultCenter] removeObserver:self name:AVCaptureDeviceWasConnectedNotification object:nil];
  [[NSNotificationCenter defaultCenter] removeObserver:self name:AVCaptureDeviceWasDisconnectedNotification object:nil];
}

- (NSButton *)buttonWithImage:(NSImage *)image tooltip:(NSString *)tooltip action:(SEL)action
{
  NSButton *button = [[NSButton alloc] initWithFrame:CGRectMake(0, 0, 29, DEToolbarButtonHeight)];
  [image setTemplate:YES];
  button.image = image;
  button.toolTip = tooltip;
  button.bezelStyle = NSBezelStyleTexturedRounded;
  button.action = action;
  return button;
}

- (NSMenuItem *)menuItemWithTitle:(NSString *)title
                           action:(SEL)action
                              key:(NSString *)key
                         modifier:(NSEventModifierFlags)modifier
{
  NSMenuItem *item = [[NSMenuItem alloc] initWithTitle:title action:action keyEquivalent:key];
  item.keyEquivalentModifierMask = modifier;
  return item;
}

- (void)_recreateCameraMenus
{
  _frontCameraMenuItem.submenu = [self frontCameraMenu];
  _rearCameraMenuItem.submenu = [self rearCameraMenu];
}

- (void)_cameraMenuChanged:(NSNotification *)notif
{
  id object = notif.object;
  if (![object isKindOfClass:AVCaptureDevice.class]) {
    return;
  }
  AVCaptureDevice *device = object;
  if ([device hasMediaType:AVMediaTypeVideo]) {
    auto __weak weakSelf = self;
    dispatch_async(dispatch_get_main_queue(), ^{
      [weakSelf _recreateCameraMenus];
    });
  }
}

- (NSMenu *)_cameraMenuWithSelector:(SEL)action
{
  NSMenu *menu = [[NSMenu alloc] initWithTitle:@""];
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wdeprecated-declarations"
  // TODO: migrate off of deprecated devicesWithMediaType:
  NSArray<AVCaptureDevice *> *devices = [AVCaptureDevice devicesWithMediaType:AVMediaTypeVideo];
#pragma clang diagnostic pop

  // Inject a "None" item to the list of available devices in case the designer want's to make a specific prototype with one device not available.
  NSMenuItem *noneItem = [self menuItemWithTitle:@"None" action:action key:@"" modifier:0];
  noneItem.representedObject = kDUnavailableCameraID;
  [menu addItem:noneItem];

  for (AVCaptureDevice *device in devices) {
    NSMenuItem *item = [self menuItemWithTitle:device.localizedName action:action key:@"" modifier:0];
    item.representedObject = device.uniqueID;
    [menu addItem:item];
  }
  return menu;
}

- (NSMenu *)frontCameraMenu
{
  return [self _cameraMenuWithSelector:@selector(viewerFrontCameraDeviceSelected:)];
}

- (NSMenu *)rearCameraMenu
{
  return [self _cameraMenuWithSelector:@selector(viewerRearCameraDeviceSelected:)];
}

- (void)setRecordingState:(DEToolbarRecordingState)recordingState
{
  DSetterReturnIfSameValue(_recordingState, recordingState);

  _recordingState = recordingState;

  // Determine if the record start and record stop buttons should be shown in this state.
  BOOL shouldShowRecordStart = NO;
  BOOL shouldShowRecordStop = NO;
  switch (recordingState) {
    case DEToolbarRecording:
      shouldShowRecordStop = YES;
      break;
    case DEToolbarNotRecording:
      shouldShowRecordStart = YES;
      break;
    case DEToolbarPreparedForRecording:
    case DEToolbarProcessingRecording:
      break;
    default:
      DE_SWITCH_UNEXPECTED_VALUE_REPORT(DEToolbarRecordingState, recordingState);
      break;
  }

  // Update toolbar for both record start and record stop.
  [self _toolbarItemWithIdentifier:kDEViewToolbarItemRecordStart shouldBeShown:shouldShowRecordStart];
  [self _toolbarItemWithIdentifier:kDEViewToolbarItemRecordStop shouldBeShown:shouldShowRecordStop];
}

- (void)_toolbarItemWithIdentifier:(NSString *)identifier shouldBeShown:(BOOL)shouldBeShown
{
  // Find if and where it exists in the toolbar.
  const NSUInteger indexOfToolbarItem = [self.toolbar.items
    indexOfObjectPassingTest:^BOOL(__kindof NSToolbarItem *_Nonnull item, NSUInteger idx, BOOL *_Nonnull stop) {
      return item.itemIdentifier == identifier;
    }];

  if (shouldBeShown) {
    if (indexOfToolbarItem == NSNotFound) {
      // Should be shown, but not found, so insert it at end.
      [self.toolbar insertItemWithItemIdentifier:identifier atIndex:self.toolbar.items.count - 1];
    }
  } else {
    if (indexOfToolbarItem != NSNotFound) {
      // Should not be shown and found, so remove it.
      [self.toolbar removeItemAtIndex:indexOfToolbarItem];
    }
  }
}

#pragma mark - NSToolbarDelegate

- (NSToolbarItem *)toolbar:(NSToolbar *)toolbar
      itemForItemIdentifier:(NSString *)itemIdentifier
  willBeInsertedIntoToolbar:(BOOL)flag
{
  NSView *toolbarItemView;
  NSMenuItem *menuAlternative;
  if (itemIdentifier == kDEViewToolbarItemRestart) {
    toolbarItemView = [self buttonWithImage:[self.class bundleImageNamed:@"toolbar_reload"]
                                    tooltip:NSLocalizedString(@"Restart Prototype", nil)
                                     action:@selector(viewerRestart:)];
    menuAlternative = [[NSMenuItem alloc] initWithTitle:NSLocalizedString(@"Restart Prototype", nil)
                                                 action:@selector(viewerRestart:)
                                          keyEquivalent:@""];
  } else if (itemIdentifier == kDEViewToolbarItemRecordStart) {
    toolbarItemView = [self buttonWithImage:[self.class bundleImageNamed:@"toolbar_record"]
                                    tooltip:NSLocalizedString(@"Record Prototype", nil)
                                     action:@selector(viewerBeginRecordScreen:)];
    menuAlternative = [[NSMenuItem alloc] initWithTitle:NSLocalizedString(@"Record Prototype", nil)
                                                 action:@selector(viewerBeginRecordScreen:)
                                          keyEquivalent:@""];
  } else if (itemIdentifier == kDEViewToolbarItemRecordStop) {
    toolbarItemView = [self buttonWithImage:[self.class bundleImageNamed:@"toolbar_stoprecord"]
                                    tooltip:NSLocalizedString(@"Stop Recording Prototype", nil)
                                     action:@selector(viewerEndRecordScreen:)];
    menuAlternative = [[NSMenuItem alloc] initWithTitle:NSLocalizedString(@"Stop Recording Prototype", nil)
                                                 action:@selector(viewerEndRecordScreen:)
                                          keyEquivalent:@""];
  } else if (itemIdentifier == kDEViewToolbarItemSettings) {
    NSPopUpButton *button = [[NSPopUpButton alloc] initWithFrame:CGRectMake(0, 0, 44, DEToolbarButtonHeight)
                                                       pullsDown:YES];
    NSMenu *menu = [NSMenu new];
    NSMenuItem *icon = [[NSMenuItem alloc] initWithTitle:@"" action:nil keyEquivalent:@""];
    icon.image = [self.class bundleImageNamed:@"toolbar_options"];
    [icon.image setTemplate:YES];
    [menu addItem:icon];

    // Add menu items here
    [menu addItem:[self menuItemWithTitle:NSLocalizedString(@"Toggle Frame", nil)
                                   action:@selector(viewerToggleDeviceFrame:)
                                      key:@"d"
                                 modifier:NSEventModifierFlagOption]];
    [menu addItem:[self menuItemWithTitle:NSLocalizedString(@"Toggle Hand", nil)
                                   action:@selector(viewerToggleDeviceHand:)
                                      key:@"h"
                                 modifier:NSEventModifierFlagOption]];
    [menu addItem:[self menuItemWithTitle:NSLocalizedString(@"Flip Hand", nil)
                                   action:@selector(viewerFlipDeviceHand:)
                                      key:@""
                                 modifier:0]];

    [menu addItem:[NSMenuItem separatorItem]];
    [menu addItem:[self menuItemWithTitle:NSLocalizedString(@"Enable Interface Orientation", nil)
                                   action:@selector(viewerEnableInterfaceOrientation:)
                                      key:@""
                                 modifier:0]];
    unichar left = NSLeftArrowFunctionKey;
    [menu addItem:[self menuItemWithTitle:NSLocalizedString(@"Rotate Left", nil)
                                   action:@selector(viewerRotateDeviceLeft:)
                                      key:[NSString stringWithCharacters:&left length:1]
                                 modifier:NSEventModifierFlagCommand | NSEventModifierFlagOption]];
    unichar right = NSRightArrowFunctionKey;
    [menu addItem:[self menuItemWithTitle:NSLocalizedString(@"Rotate Right", nil)
                                   action:@selector(viewerRotateDeviceRight:)
                                      key:[NSString stringWithCharacters:&right length:1]
                                 modifier:NSEventModifierFlagCommand | NSEventModifierFlagOption]];
    [menu addItem:[NSMenuItem separatorItem]];
    [menu addItem:[self menuItemWithTitle:NSLocalizedString(@"Mini Viewer", nil)
                                   action:@selector(viewerMinimizeViewer:)
                                      key:@"f"
                                 modifier:NSEventModifierFlagCommand | NSEventModifierFlagOption]];
    [menu addItem:[self menuItemWithTitle:NSLocalizedString(@"Full Screen Viewer", nil)
                                   action:@selector(viewerFullscreenViewer:)
                                      key:@"f"
                                 modifier:NSEventModifierFlagShift | NSEventModifierFlagCommand]];
    [menu addItem:[self menuItemWithTitle:NSLocalizedString(@"1:1 Viewer", nil)
                                   action:@selector(viewerToggleOneToOneViewer:)
                                      key:@"0"
                                 modifier:NSEventModifierFlagCommand | NSEventModifierFlagOption]];
    [menu addItem:[NSMenuItem separatorItem]];

    NSMenu *appearanceMenu = [[NSMenu alloc] initWithTitle:@""];
    [appearanceMenu addItem:[self menuItemWithTitle:NSLocalizedString(@"Light", nil)
                                             action:@selector(viewerLightAppearance:)
                                                key:@""
                                           modifier:0]];
    [appearanceMenu addItem:[self menuItemWithTitle:NSLocalizedString(@"Dark", nil)
                                             action:@selector(viewerDarkAppearance:)
                                                key:@""
                                           modifier:0]];

    NSMenuItem *appearanceMenuItem =
      [[NSMenuItem alloc] initWithTitle:NSLocalizedString(@"Appearance", @"Select the theme from Light and Dark")
                                 action:nil
                          keyEquivalent:@""];
    appearanceMenuItem.submenu = appearanceMenu;
    [menu addItem:appearanceMenuItem];

    [menu addItem:[NSMenuItem separatorItem]];
    [menu addItem:[self menuItemWithTitle:NSLocalizedString(@"Enable Soft Keyboard", nil)
                                   action:@selector(viewerEnableSoftKeyboard:)
                                      key:@""
                                 modifier:0]];

    [menu addItem:[NSMenuItem separatorItem]];
    [menu addItem:[self menuItemWithTitle:NSLocalizedString(@"Take Screenshot", nil)
                                   action:@selector(viewerTakeSnapshot:)
                                      key:@""
                                 modifier:0]];
    NSMenuItem *screenShotAlternateMenu = [self menuItemWithTitle:NSLocalizedString(@"Take Screenshot\u2026", nil)
                                                           action:@selector(viewerTakeSnapshot:)
                                                              key:@""
                                                         modifier:0];

    screenShotAlternateMenu.keyEquivalentModifierMask = NSEventModifierFlagOption;
    screenShotAlternateMenu.alternate = YES;
    [menu addItem:screenShotAlternateMenu];

    [menu addItem:[NSMenuItem separatorItem]];
    [menu addItem:[self menuItemWithTitle:NSLocalizedString(@"Toggle Slow Animations", nil)
                                   action:@selector(viewerToggleSlowAnimations:)
                                      key:@"t"
                                 modifier:NSEventModifierFlagCommand]];

    [menu addItem:[NSMenuItem separatorItem]];
    _frontCameraMenuItem = [[NSMenuItem alloc]
      initWithTitle:NSLocalizedString(@"Front Camera", @"Select the device to emulate the front camera")
             action:nil
      keyEquivalent:@""];
    _frontCameraMenuItem.submenu = [self frontCameraMenu];
    [menu addItem:_frontCameraMenuItem];
    _rearCameraMenuItem = [[NSMenuItem alloc]
      initWithTitle:NSLocalizedString(@"Rear Camera", @"Select the device to emulate the rear camera")
             action:nil
      keyEquivalent:@""];
    _rearCameraMenuItem.submenu = [self rearCameraMenu];
    [menu addItem:_rearCameraMenuItem];

    button.menu = menu;
    button.bezelStyle = NSBezelStyleTexturedRounded;
    toolbarItemView = button;
    menuAlternative = [[NSMenuItem alloc] initWithTitle:NSLocalizedString(@"Viewer", nil) action:nil keyEquivalent:@""];
    [menuAlternative setSubmenu:menu];
  }

  NSToolbarItem *toolbarItem;
  if (toolbarItemView) {
    toolbarItem = [[NSToolbarItem alloc] initWithItemIdentifier:itemIdentifier];
    toolbarItem.view = toolbarItemView;
    toolbarItem.menuFormRepresentation = menuAlternative;
  }
  return toolbarItem;
}

- (NSArray *)toolbarDefaultItemIdentifiers:(NSToolbar *)toolbar
{
  return @[
    NSToolbarFlexibleSpaceItemIdentifier,
    kDEViewToolbarItemRestart,
    kDEViewToolbarItemRecordStart,
    kDEViewToolbarItemSettings
  ];
}

- (NSArray *)toolbarAllowedItemIdentifiers:(NSToolbar *)toolbar
{
  return [[self toolbarDefaultItemIdentifiers:toolbar] arrayByAddingObject:kDEViewToolbarItemRecordStop];
}

@end
