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

#import "DESettingsWindowController.h"

#import <DYDesktop/DYTabViewController.h>
#import <DYDesktop/DYTabViewItem.h>
#import <DYDesktop/DYTabViewProtocol.h>
#import <EditorLib/DEAIGenerationSettingsViewController.h>
#import <EditorLib/DEPreferenceCategory.h>
#import <EditorLib/DESettingsLibraryViewController.h>
#import <EditorLib/DESettingsPreferenceView.h>
#import <EditorUtils/NSBundle+ImageLoading.h>

static CGFloat const kDESettingsWindowContentWidth = 620.;
static CGFloat const kDESettingsWindowContentHeight = 203.;

@implementation DESettingsWindowController {
  DYTabViewController *_tabViewController;
  DYTabViewItem *_aiTabItem;
  DYTabViewItem *_componentsTabItem;
  NSDictionary<NSString *, DEPreferenceCategory *> *_editablePreferences;
}

- (instancetype)initWithEditablePreferences:(NSDictionary<NSString *, DEPreferenceCategory *> *)editablePreferences
{
  self = [super initWithWindow:nil];
  if (self) {
    _editablePreferences = [editablePreferences copy];
  }
  return self;
}

- (void)loadWindow
{
  NSWindow *const w = [[NSWindow alloc]
    initWithContentRect:NSMakeRect(0, 0, kDESettingsWindowContentWidth, kDESettingsWindowContentHeight)
              styleMask:NSWindowStyleMaskTitled | NSWindowStyleMaskClosable
                backing:NSBackingStoreBuffered
                  defer:NO];

  w.acceptsMouseMovedEvents = YES;
  w.collectionBehavior = NSWindowCollectionBehaviorDefault;
  w.toolbarStyle = NSWindowToolbarStylePreference;

  _tabViewController = [DYTabViewController new];
  _tabViewController.tabSize = [DYSize W:[DYDimension Fixed:kDESettingsWindowContentWidth] H:DYDimension.Auto];
  _tabViewController.tabStyle = NSTabViewControllerTabStyleToolbar;

  // General
  [_tabViewController
    addTabViewItem:[[DYTabViewItem alloc]
                     initWithView:[[DESettingsPreferenceView alloc]
                                    initWithEditablePreferences:_editablePreferences[DEPreferenceCategoryGeneral]
                                                        message:nil]
                            title:NSLocalizedString(@"General", @"General preference pane title")
                            image:[self tabImageNamed:@"Preferences-General"]]];

  // Canvas
  [_tabViewController
    addTabViewItem:[[DYTabViewItem alloc]
                     initWithView:[[DESettingsPreferenceView alloc]
                                    initWithEditablePreferences:_editablePreferences[DEPreferenceCategoryCanvas]
                                                        message:nil]
                            title:NSLocalizedString(@"Canvas", @"Canvas preference pane title")
                            image:[self tabImageNamed:@"Preferences-Canvas"]]];

  // Graph
  [_tabViewController
    addTabViewItem:[[DYTabViewItem alloc]
                     initWithView:[[DESettingsPreferenceView alloc]
                                    initWithEditablePreferences:_editablePreferences[DEPreferenceCategoryGraph]
                                                        message:nil]
                            title:NSLocalizedString(@"Patches", @"Patches preference pane title")
                            image:[self tabImageNamed:@"Preferences-Graph"]]];

  // Viewer
  [_tabViewController
    addTabViewItem:[[DYTabViewItem alloc]
                     initWithView:[[DESettingsPreferenceView alloc]
                                    initWithEditablePreferences:_editablePreferences[DEPreferenceCategoryViewer]
                                                        message:nil]
                            title:NSLocalizedString(@"Viewer", @"Viewer preference pane title")
                            image:[self tabImageNamed:@"Preferences-Viewer"]]];

  // Components
  _componentsTabItem = [[DYTabViewItem alloc] initWithViewController:[DESettingsLibraryViewController new]
                                                               image:[self tabImageNamed:@"Preferences-Components"]];
  [_tabViewController addTabViewItem:_componentsTabItem];

  // AI
  _aiTabItem = [[DYTabViewItem alloc] initWithViewController:[DEAIGenerationSettingsViewController new]
                                                       image:[self _aiTabImage]];
  [_tabViewController addTabViewItem:_aiTabItem];

  DEPreferenceCategory *const experimentsCategory = _editablePreferences[DEPreferenceCategoryExperiments];
  if (experimentsCategory.hasSections) {
    [_tabViewController
      addTabViewItem:
        [[DYTabViewItem alloc]
          initWithView:
            [[DESettingsPreferenceView alloc]
              initWithEditablePreferences:experimentsCategory
                                  message:
                                    NSLocalizedString(
                                      @"The following preferences are features we are prototyping/experimenting with and would love feedback. These features may never be fully integrated into Origami Studio and will possibly be removed in future updates.",
                                      @"Introduction text for experiments preferences section")]
                 title:NSLocalizedString(@"Experiments", @"Experiments preference pane title")
                 image:[self tabImageNamed:@"Preferences-Tests"]]];
  }

  w.contentViewController = _tabViewController;

  self.window = w;
}

- (NSImage *)tabImageNamed:(NSString *)imageNamed
{
  NSImage *image = [self.class bundleImageNamed:imageNamed];
  [image setTemplate:YES];
  return image;
}

- (NSImage *)_aiTabImage
{
  NSImage *const image =
    [NSImage imageWithSystemSymbolName:@"sparkles"
              accessibilityDescription:NSLocalizedString(@"AI", @"AI settings tab icon description")];
  return image ?: [NSImage new];
}

- (void)selectWithTitle:(NSString *)title
{
  const NSUInteger desiredTabIndex = [_tabViewController.childViewControllers
    indexOfObjectPassingTest:^BOOL(__kindof NSViewController *_Nonnull vc, NSUInteger idx, BOOL *_Nonnull stop) {
      return [vc.title isEqualToString:title];
    }];

  if (desiredTabIndex != NSNotFound) {
    _tabViewController.selectedTabViewItemIndex = desiredTabIndex;
  }
}

- (void)openLocalLibraries
{
  [self selectWithTitle:@"Components"];
  [self.window makeKeyAndOrderFront:nil];
  [_componentsTabItem.viewController openLocalLibraries];
}

- (void)openAISettings
{
  const NSUInteger desiredTabIndex = [_tabViewController.childViewControllers indexOfObject:_aiTabItem.viewController];
  if (desiredTabIndex != NSNotFound) {
    _tabViewController.selectedTabViewItemIndex = desiredTabIndex;
  }
  [self.window makeKeyAndOrderFront:nil];
}

@end
