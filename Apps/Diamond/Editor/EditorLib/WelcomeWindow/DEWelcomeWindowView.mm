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

#import "DEWelcomeWindowView.h"

#import <Common/OrigamiRemoteFileURL.h>
#import <DEDevice/DEDeviceInfo.h>
#import <DEDevice/DEDeviceLibrary.h>
#import <DEReportObjC/DEReportObjC.h>
#import <DYDesktop/DYContainerView+Subclass.h>
#import <EditorLib/DEWelcomeWindowTabItemVC.h>
#import <EditorUtils/NSBundle+ImageLoading.h>
#import <Model/DEWelcomeWindowSection.h>
#import <Utils/NSArray+DAdditions.h>
#import <Utils/NSEvent+DAdditions.h>
#import <WelcomeWindowCore/DEWelcomeWindowComponentStoreProvider.h>

#import "DEWelcomeWindowCollectionContentVC.h"
#import "DEWelcomeWindowComponentResponder.h"
#import "DEWelcomeWindowExamplesVM.h"
#import "DEWelcomeWindowFileContainerView.h"
#import "DEWelcomeWindowHeaderView.h"
#import "DEWelcomeWindowOpenFileView.h"
#import "DEWelcomeWindowSidebarItem.h"
#import "DEWelcomeWindowSidebarSectionItem.h"
#import "DEWelcomeWindowTabView.h"
#import "DEWelcomeWindowTemplatesFetcher.h"
#import "DEWelcomeWindowTemplatesVM.h"
#import "DEWelcomeWindowTutorialsVM.h"

static DEWelcomeWindowSidebarSectionItem *DETemplateItems(void)
{
  const auto items = [@[
    @[ DEDefaultAndroidDeviceKey, @"ww_device-nexus" ],
    @[ DEDefaultiOSDeviceKey, @"ww_device-iphone-17-pro" ],
    @[ DEDefaultMacOSDeviceKey, @"ww_device-macbook-pro" ],
  ] map:^id(NSArray<NSString *> *keyAndIcon) {
    const auto device = [[DEDeviceLibrary sharedLibrary] deviceWithKey:keyAndIcon[0]];
    return [DEWelcomeWindowSidebarItem
      templateWithIcon:[DEWelcomeWindowSidebarItem bundleImageNamed:keyAndIcon[1]]
                 title:device.displayName
              subtitle:[NSString stringWithFormat:@"%.0fx%.0f", device.screenSize.width, device.screenSize.height]
                   key:device.key];
  }];

  return [[DEWelcomeWindowSidebarSectionItem alloc]
    initWithTitle:NSLocalizedString(@"New File", @"Header for the Welcome Window sidebar")
      buttonTitle:nil
            items:items
          section:DEWelcomeWindowSectionNewFile];
}

static DEWelcomeWindowSidebarSectionItem *DERecentFileItems(void)
{
  const auto items = [NSDocumentController.sharedDocumentController.recentDocumentURLs map:^id(NSURL *url) {
    return [DEWelcomeWindowSidebarItem
      fileWithIcon:[NSWorkspace.sharedWorkspace iconForFile:url.relativePath]
             title:url.lastPathComponent.stringByDeletingPathExtension
          subtitle:url.relativePath.stringByDeletingLastPathComponent.stringByAbbreviatingWithTildeInPath
               url:url];
  }];

  return [[DEWelcomeWindowSidebarSectionItem alloc]
    initWithTitle:NSLocalizedString(@"Recent Files", @"Header for the Welcome Window")
      buttonTitle:nil
            items:items
          section:DEWelcomeWindowSectionRecentFiles];
}

@interface DEWelcomeWindowView () <DEWelcomeWindowOpenFileViewDelegate,
                                   DEWelcomeWindowFileContainerViewDelegate,
                                   DEWelcomeWindowTemplatesDelegate,
                                   DEWelcomeWindowTabItemPreferencesDelegate,
                                   DEWelcomeWindowComponentsDelegate,
                                   DEWelcomeWindowCollectionContentVCSearchDelegate>

@end

@implementation DEWelcomeWindowView {
  NSArray<NSDictionary<NSString *, NSString *> *> *_recentFiles;
  NSArray<NSURL *> *_recentURLs;
  NSArray<NSDictionary *> *_templates;

  DEWelcomeWindowFileContainerView *_filesContainerView;
  DEWelcomeWindowCollectionContentVC *_templatesVC;
  DEWelcomeWindowTemplatesVM *_templatesVM;
  DEWelcomeWindowCollectionContentVC *_tutorialsVC;
  DEWelcomeWindowTutorialsVM *_tutorialsVM;
  DEWelcomeWindowCollectionContentVC *_examplesVC;
  DEWelcomeWindowExamplesVM *_examplesVM;
  DEWelcomeWindowCollectionContentVC *_componentsVC;
  DEWelcomeWindowFilteredContentVM *_componentsVM;

  DEWelcomeWindowTabView *_tabView;
}

- (instancetype)initWithFrame:(CGRect)frame
{
  self = [super initWithFrame:frame];
  if (!self) {
    return nil;
  }
  self.root.size = [DYSize fromCGSize:frame.size];
  [self setupViews];

  [self updateFileSectionItems];

  return self;
}

- (void)setupViews
{
  self.root.direction = DYContainerDirectionHorizontal;
  self.window.opaque = NO;

  const auto leftColumn = [[NSVisualEffectView alloc] initWithFrame:NSZeroRect];
  leftColumn.blendingMode = NSVisualEffectBlendingModeBehindWindow;
  leftColumn.material = NSVisualEffectMaterialSidebar;

  const auto leftNode = [DYContainer newWithView:(id<DYViewProtocol>)leftColumn];
  leftNode.direction = DYContainerDirectionVertical;
  leftNode.size = [DYSize W:[DYDimension Fixed:260] H:DYDimension.Grow];

  [self.root addChild:leftNode];

  const auto headerView = [DEWelcomeWindowHeaderView new];
  const auto headerNode = [DYNode newWithView:headerView];
  headerNode.size = [DYSize W:DYDimension.Grow H:DYDimension.Auto];

  _filesContainerView = [DEWelcomeWindowFileContainerView new];
  _filesContainerView.delegate = self;
  const auto filesNode = [DYNode newWithView:_filesContainerView];
  filesNode.size = [DYSize Same:DYDimension.Grow];
  _filesContainerView.nextResponder = headerView;

  const auto openFileView = [DEWelcomeWindowOpenFileView new];
  openFileView.delegate = self;
  const auto openFileNode = [DYNode newWithView:openFileView];
  openFileNode.size = [DYSize W:DYDimension.Grow H:DYDimension.Auto];

  [leftNode addChild:openFileNode];
  [leftNode addChild:filesNode];
  [leftNode addChild:headerNode];

  _templatesVM =
    [[DEWelcomeWindowTemplatesVM alloc] initWithFetcher:[DEWelcomeWindowTemplatesFetcher templatesFetcher]];
  _templatesVM.delegate = self;

  _templatesVC = [[DEWelcomeWindowCollectionContentVC alloc] initWithVM:_templatesVM];
  _templatesVC.syncSearchDelegate = self;
  DEWelcomeWindowTabItemVC *templatesItem =
    [[DEWelcomeWindowTabItemVC alloc] initWithCollectionVC:_templatesVC
                                                     title:NSLocalizedString(@"Patterns", @"Tab view header")
                                                  iconName:@"welcome_window_templates_icon"
                                     withPreferencesButton:NO];

  _examplesVM = [[DEWelcomeWindowExamplesVM alloc] initWithFetcher:[DEWelcomeWindowTemplatesFetcher examplesFetcher]];

  _examplesVC = [[DEWelcomeWindowCollectionContentVC alloc] initWithVM:_examplesVM];
  _examplesVC.syncSearchDelegate = self;
  DEWelcomeWindowTabItemVC *examplesItem =
    [[DEWelcomeWindowTabItemVC alloc] initWithCollectionVC:_examplesVC
                                                     title:NSLocalizedString(@"Examples", @"Tab view header")
                                                  iconName:@"welcome_window_examples_icon"
                                     withPreferencesButton:NO];

  _tutorialsVM =
    [[DEWelcomeWindowTutorialsVM alloc] initWithFetcher:[DEWelcomeWindowTemplatesFetcher tutorialsFetcher]];

  _tutorialsVC = [[DEWelcomeWindowCollectionContentVC alloc] initWithVM:_tutorialsVM];
  _tutorialsVC.syncSearchDelegate = self;
  DEWelcomeWindowTabItemVC *tutorialsItem =
    [[DEWelcomeWindowTabItemVC alloc] initWithCollectionVC:_tutorialsVC
                                                     title:NSLocalizedString(@"Tutorials", @"Tab view header")
                                                  iconName:@"welcome_window_tutorial_icon"
                                     withPreferencesButton:NO];

  NSMutableArray *tabItems = [NSMutableArray arrayWithArray:@[ templatesItem, examplesItem, tutorialsItem ]];

  if (id<DEWelcomeWindowComponentStoreProvider> const componentStoreProvider =
        DEWelcomeWindowComponentStoreRegistry.provider) {
    _componentsVM = [componentStoreProvider componentsViewModelWithDelegate:self];

    _componentsVC = [[DEWelcomeWindowCollectionContentVC alloc] initWithVM:_componentsVM];
    _componentsVC.syncSearchDelegate = self;

    DEWelcomeWindowTabItemVC *componentsItem =
      [[DEWelcomeWindowTabItemVC alloc] initWithCollectionVC:_componentsVC
                                                       title:NSLocalizedString(@"Components", @"Tab view header")
                                                    iconName:@"welcome_window_component_icon"
                                       withPreferencesButton:YES];
    componentsItem.delegate = self;
    [tabItems addObject:componentsItem];
  }

  _tabView = [[DEWelcomeWindowTabView alloc]
    initWithTitle:NSLocalizedString(@"Getting Started", @"Title of the section for templates & tutorials")
         tabItems:tabItems];

  const auto tabNode = [DYNode newWithView:_tabView];
  tabNode.size = [DYSize Same:DYDimension.Grow];
  [self.root addChild:tabNode];

  self.backgroundColor = [NSColor clearColor];
}

- (void)selectGettingStartedSectionItem:(NSUInteger)tabIndex
{
  [self->_filesContainerView selectGettingStartedSectionItem:tabIndex];
}

- (void)showComponentLibraryWithIdentifier:(NSString *)libraryIdentifier
{
  [_componentsVC showComponentLibraryWithIdentifier:libraryIdentifier];
}

- (void)updateFileSectionItems
{
  _filesContainerView.items = @[
    _tabView.welcomeWindowSection,
    DETemplateItems(),
    DERecentFileItems(),
  ];
}

#pragma mark - DEWelcomeWindowOpenFileViewDelegate

- (void)welcomeWindowOpenFileViewDidOpen:(DEWelcomeWindowOpenFileView *)view
{
  [self.delegate welcomeWindowDidOpenOtherDocument];
}

#pragma mark - DEWelcomeWindowFileContainerViewDelegate

- (void)welcomeWindowFileContainerView:(DEWelcomeWindowFileContainerView *)view
                      didSelectSection:(DEWelcomeWindowSidebarSectionItem *)sectionItem
                                  item:(DEWelcomeWindowSidebarItem *)item
{
  switch (sectionItem.section) {
    case DEWelcomeWindowSectionNewFile: {
      [item
        matchTemplate:^(
          NSImage *_Nonnull icon, NSString *_Nonnull title, NSString *_Nonnull subtitle, NSString *_Nonnull key) {
          [self.delegate welcomeWindowDidCreateTemplateWithDeviceKey:key];
        }
                 file:NULL
                  tab:NULL];
      break;
    }
    case DEWelcomeWindowSectionRecentFiles: {
      [item
        matchTemplate:NULL
                 file:^(
                   NSImage *_Nonnull icon, NSString *_Nonnull title, NSString *_Nonnull subtitle, NSURL *_Nonnull url) {
                   [self.delegate welcomeWindowDidOpenRecentURL:url];
                 }
                  tab:NULL];
      break;
    }
    case DEWelcomeWindowSectionGettingStarted: {
      [item matchTemplate:NULL
                     file:NULL
                      tab:^(NSImage *_Nonnull icon, NSString *_Nonnull title, NSInteger index, BOOL current) {
                        NSInteger oldIndex = self->_tabView.indexSelected;
                        self->_tabView.indexSelected = index;
                        [self->_filesContainerView updateGettingStartedSection:self->_tabView.welcomeWindowSection
                                                                      oldIndex:oldIndex
                                                                      newIndex:index];
                      }];
      break;
    }
    default:
      DE_SWITCH_UNEXPECTED_VALUE_REPORT(DEWelcomeWindowSection, sectionItem.section);
      break;
  }
}

#pragma mark - DEWelcomeWindowTemplatesDelegate

- (void)selectedTemplateURL:(NSURL *)URL
{
  [self.delegate welcomeWindowDidCreateTemplateWithURL:URL];
}

#pragma mark - DEWelcomeWindowTabItemPreferencesDelegate

- (void)openComponentsPreferences
{
  [self.delegate welcomeWindowOpenComponentsPreferencesWithLocalLibraries:NO];
}

#pragma mark - DEWelcomeWindowComponentsDelegate

- (void)openLayerPickerForItem:(DEWelcomeWindowItem *)item
{
  [self.delegate welcomeWindowDidOpenLayerPickerForItem:item];
}

#pragma mark - DEWelcomeWindowCollectionContentVCSearchDelegate

- (void)collectionViewController:(DEWelcomeWindowCollectionContentVC *)controller syncSearchText:(NSString *)searchText
{
  // Sync search text across all collection view controllers
  // Skip the controller that triggered the search to avoid infinite loops

  if (controller != _templatesVC) {
    [_templatesVC updateSearchTextWithoutSync:searchText];
  }

  if (controller != _examplesVC) {
    [_examplesVC updateSearchTextWithoutSync:searchText];
  }

  if (controller != _tutorialsVC) {
    [_tutorialsVC updateSearchTextWithoutSync:searchText];
  }

  if (controller != _componentsVC) {
    [_componentsVC updateSearchTextWithoutSync:searchText];
  }
}

@end
