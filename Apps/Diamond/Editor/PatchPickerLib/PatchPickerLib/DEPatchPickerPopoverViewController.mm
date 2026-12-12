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

#import "DEPatchPickerPopoverViewController.h"

#import <QuartzCore/QuartzCore.h>

#import <ComponentStoreManager/DEComponentStoreManager.h>
#import <DEReportObjC/DEReportObjC.h>
#import <DYDesktop/DYContainerView.h>
#import <DYDesktop/DYContainerView+Subclass.h>
#import <DYDesktop/DYImageView.h>
#import <DYDesktop/DYLabel.h>
#import <DYDesktop/DYPushButton.h>
#import <DYDesktop/DYSegmentedControl.h>
#import <DYDesktop/DYTextField.h>
#import <DYDesktop/DYView.h>
#import <DYLayout/DYLayout.h>
#import <EditorLib/DEEditorControllerInterface.h>
#import <EditorLib/DEKeyboardHelper.h>
#import <EditorLib/DEModelController.h>
#import <EditorLib/DEPatchLibrary.h>
#import <EditorLib/DEPatchPickerCollectionViewCategory.h>
#import <EditorLib/DEPatchPickerCollectionViewFooter.h>
#import <EditorLib/DEPatchPickerCollectionViewHeader.h>
#import <EditorLib/DEPatchPickerItemModelIdentifier.h>
#import <EditorLib/DEPatchPickerItemStaticData.h>
#import <EditorLib/DEStyle.h>
#import <EditorLib/DESystemLookup.h>
#import <EditorLib/DEWelcomeWindow.h>
#import <EditorLib/DEWelcomeWindowController.h>
#import <EditorLib/DEWelcomeWindowFileContainerView.h>
#import <EditorLib/DEWelcomeWindowViewController.h>
#import <EditorLib/NSImage+LayerIcons.h>
#import <Model/DECommonPatches.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEPatchType.h>
#import <Model/DEPortModel.h>
#import <OrigamiStyles/NSColor+DEColors.h>
#import <OrigamiStyles/NSFont+DEFonts.h>
#import <PatchPickerCore/DEPatchPickerAsyncSectionController.h>
#import <PatchPickerCore/DEPatchSuggestionModel.h>
#import <PatchPickerCore/DEPatchSuggestionsLoggingProvider.h>
#import <PatchPickerCore/DEPatchSuggestionsProvider.h>
#import <Utils/DESafeAccess.h>
#import <Utils/NSArray+DAdditions.h>
#import <Utils/NSEvent+DAdditions.h>

#import "DEPatchPickerAsyncSectionUtils.h"
#import "DEPatchPickerCollectionView.h"
#import "DEPatchPickerCollectionViewItem.h"
#import "DEPatchPickerInfoContainer.h"
#import "DEPatchPickerItemModel+Factories.h"
#import "DEPatchPickerSearchTextField.h"
#import "DEPatchPickerSectionControllerProvidesUI.h"

#define NUM_RECENT_ITEMS 3

static NSString *const kDEPatchPickerCustomizationIdentifier = @"com.facebook.origami.patch_picker";
static NSString *const kDELayerPickerCustomizationIdentifier = @"com.facebook.origami.layer_picker";
static NSString *const kDECommonPatchesTouchBarIdentifier = @"com.facebook.origami.common_patches";
static NSString *const kDECommonLayersTouchBarIdentifier = @"com.facebook.origami.common_layers";
static NSString *const kDERecentPatchesTouchBarIdentifier = @"com.facebook.origami.recent_patches";
static NSString *const kDERecentLayersTouchBarIdentifier = @"com.facebook.origami.recent_layers";

static const BOOL kDEPatchPickerEnableAnimations =
  NO; // TODO: Collection view animations will require extra effort beyond just changing this to YES
static const NSUInteger kDEPatchPickerWidth = 700;
static const NSUInteger kDEPatchPickerHeight = 480;
static const NSUInteger kDEPatchPickerSearchBarHeight = 40;
static const CGFloat kDEPatchPickerSearchBarLeftPadding = 13.5;
static const NSUInteger kDEPatchPickerSearchBarRightPadding = 12;
static const NSUInteger kDEPatchPickerSearchIconSize = 18;
static const NSUInteger kDEPatchPickerFooterHeight = 37;
static const NSUInteger kDEPatchPickerBorderSize = 1;
static const NSUInteger kDEPatchPickerScrollSnapOffset = 5;
static const CGFloat kDEPatchPickerComponentStorePaddingLeft = 8. - 2.5;
static const NSUInteger kDEPatchPickerComponentStorePaddingTop = 9;
static const NSUInteger kDEPatchPickerUpdateViewPadding = 8;
/**
 * Returns a set of patch prototypes that cannot be used for replacement.
 * Uses lazy initialization with dispatch_once to avoid global constructor overhead.
 * This replaces a global variable to fix the "declaration requires a global constructor" lint error.
 *
 * @return NSSet<NSString *>* A set of patch prototype identifiers that cannot be replaced
 */
static NSSet<NSString *> *kDEUnSelectableForReplacement()
{
  static NSSet<NSString *> *unselectable = nil;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    unselectable = [NSSet setWithObjects:DEPatchPrototypeJavascript, DEPatchPrototypeLayerPluginVariableFont, nil];
  });
  return unselectable;
}

@implementation DEPatchPickerPopoverStackView

- (instancetype)init
{
  self = [super initWithFrame:CGRectMake(0, 0, kDEPatchPickerWidth, kDEPatchPickerHeight)];
  if (!self) {
    return nil;
  }

  self.backgroundColor = [NSColor deWashLightest];

  return self;
}

- (void)viewDidMoveToWindow
{
  // We do not want to do any of this when we are in a DEPanel, only when we are in a DEPopover.
  NSView *frameView = self.window.contentView.superview;
  if ([frameView isKindOfClass:NSClassFromString(@"NSPopoverFrame")]) {
    NSView *backgroundView = [[NSView alloc] initWithFrame:frameView.bounds];
    backgroundView.wantsLayer = YES;
    backgroundView.layer.backgroundColor = [[NSColor clearColor] CGColor];
    backgroundView.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;
    [frameView addSubview:backgroundView positioned:NSWindowBelow relativeTo:frameView];
  }
}

@end

@interface DEPatchPickerPopoverViewController () <DEPatchPickerAsyncSectionPickerInterface>
@property (nonatomic, strong) DEPatchPickerPopoverStackView *view;
@end

@implementation DEPatchPickerPopoverViewController {
  DEPatchPickerSearchTextField *_searchTextField;
  DEPatchPickerToggleButtonComponent *_toggleButton;
  DEPatchPickerCollectionView *_collectionView;
  DEPatchPickerInfoContainer *_webView;
  DYView *_componentUpdateView;
  DYSegmentedControl *_sectionPicker;

  DYContainer *_componentUpdateViewNode;

  DYPushButton *_deleteComponentButton;
  DYPushButton *_replacePatchButton;
  DYPushButton *_insertPatchButton;

  DYNode *_deleteComponentButtonNode;
  DYNode *_replacePatchButtonNode;
  DYContainer *_insertPatchButtonNode;

  NSIndexPath *_previousIndexPath;
  BOOL _needsRefreshSearch;
  BOOL _needsRefreshSelected;
  BOOL _isReplacing;
  NSArray<NSString *> *_selectedPatchesPrototypes;
  DEPatchPickerViewModel *_vm;
  NSCollectionViewDiffableDataSource<DEPatchPickerSectionModel *, DEPatchPickerItemModelIdentifier *> *_ds;
  // We keep track of this separately so we can log it for analytics purposes
  NSArray<DEPatchSuggestionModel *> *_lastSuggestedPatches;
  // We store this for analytics reasons
  NSString *_lastSearchFilter;

  DEPatchLibrary *_patchLibrary;
  DEModelController *_modelController;
  id<DEEditorControllerInterface> _editorInterface;

  // Patch info parser
  DEPatchInfoDescriptionParser *_parser;

  // Patch suggestions
  id<DEPatchSuggestionsLoggingProvider> _patchSuggestionsLoggingProvider;
  id<DEPatchSuggestionsProvider> _patchSuggestionsProvider;
  id<DEPatchSuggestionsLoggingContext> _patchSuggestionsLoggingContext;

  // For showing layer picker toggle when editor focused on non-patch-only component
  BOOL _layersEnabled;

  // Section API state
  NSUInteger _lastSelectedSection;
  NSArray<id<DEPatchPickerSectionController>> *_additionalSections;
  NSArray<id<DEPatchPickerAsyncSectionController>> *_asyncSections;
  id<DEPatchPickerSectionControllerProvidesUI> _presentedSectionUI;
  // This view doesn't include the segmented control so it can be hidden
  DYView *_defaultSectionHeaderView;
  DYContainer *_defaultSectionHeaderViewNode;
  DYView *_defaultSectionFooterView;
  DYContainer *_defaultSectionFooterViewNode;
  DYView *_defaultSectionContentView;
  DYContainer *_defaultSectionContentViewNode;
  // Used to keep track of the current additional section UI
  DYView *_additionalSectionHeaderContainer;
  DYContainer *_additionalSectionHeaderContainerNode;
  DYView *_additionalSectionHeaderView;
  DYView *_additionalSectionFooterView;
  DYView *_additionalSectionContentView;

  CGSize _currentContentSize;
}
@dynamic view;

- (instancetype)initWithPatchType:(DEPatchPickerType)patchPickerType
                     patchLibrary:(DEPatchLibrary *)patchLibrary
         patchSuggestionsProvider:(nullable id<DEPatchSuggestionsProvider>)patchSuggestionsProvider
       patchSuggestionsUIProvider:(nullable id<DEPatchSuggestionsUIProvider>)patchSuggestionsUIProvider
  patchSuggestionsLoggingProvider:(nullable id<DEPatchSuggestionsLoggingProvider>)patchSuggestionsLoggingProvider
   patchSuggestionsLoggingContext:(nullable id<DEPatchSuggestionsLoggingContext>)patchSuggestionsLoggingContext
                  modelController:(DEModelController *)modelController
                  editorInterface:(id<DEEditorControllerInterface>)editorInterface
                    layersEnabled:(BOOL)layersEnabled
        selectedPatchesPrototypes:(NSArray<NSString *> *)selectedPatchesPrototypes
                      isReplacing:(BOOL)isReplacing
               additionalSections:(NSArray<id<DEPatchPickerSectionController>> *)additionalSections
             asyncResultProviders:(NSArray<id<DEPatchPickerAsyncSectionController>> *)asyncResultProviders
{
  self = [super initWithNibName:nil bundle:nil];
  if (!self) {
    return nil;
  }

  _vm = [[DEPatchPickerViewModel alloc] initWithTab:patchPickerType
                         suggestedPatchesUIProvider:patchSuggestionsUIProvider];
  _patchLibrary = patchLibrary;
  _patchSuggestionsProvider = patchSuggestionsProvider;
  _patchSuggestionsLoggingProvider = patchSuggestionsLoggingProvider;
  _patchSuggestionsLoggingContext = patchSuggestionsLoggingContext;
  _modelController = modelController;
  _editorInterface = editorInterface;
  _layersEnabled = layersEnabled;
  _selectedPatchesPrototypes = selectedPatchesPrototypes;
  _isReplacing = isReplacing;
  _itemsLoaded = NO;
  _additionalSections = additionalSections;
  _lastSelectedSection = 0;
  _asyncSections = asyncResultProviders;

  // Initialize parser
  _parser = [DEPatchInfoDescriptionParser new];
  [_parser setDelegate:self];

  // When the patch library changes, we potentially need to update our search results.
  [[NSNotificationCenter defaultCenter] addObserver:self
                                           selector:@selector(_refreshSearchWithoutReselect)
                                               name:DEPatchLibraryUpdatedNotification
                                             object:_patchLibrary];

  // Set up our async sections
  for (id<DEPatchPickerAsyncSectionController> controller in _asyncSections) {
    controller.pickerInterface = self;
  }

  return self;
}

- (void)loadView
{
  self.view = [DEPatchPickerPopoverStackView new];

  [self setPreferredContentSize:{kDEPatchPickerWidth, kDEPatchPickerHeight}];
}

- (void)viewDidLoad
{
  [super viewDidLoad];

  // Prepare our default views
  [self _configurePatchPickerInView:self.view];
  [self _refreshSearch:NO];
}

- (void)viewDidAppear
{
  [super viewDidAppear];
  [self.view layout];
  [self.view.window makeFirstResponder:_searchTextField];
  [self _selectFirstItem];
}

- (DEPatchPickerType)activeTab
{
  return _vm.activeTab;
}

- (void)setActiveTab:(DEPatchPickerType)tab
{
  // Ensure we reset our picker segment before switching tabs
  [self _switchToSegmentAtIndex:0];
  _toggleButton.tab = tab;
}

- (void)switchToAdditionalSectionAtIndex:(NSUInteger)sectionIndex
{
  // First section is the default section
  [self _switchToSegmentAtIndex:sectionIndex + 1];
}

- (NSString *)searchText
{
  return _searchTextField.stringValue;
}

- (void)setSearchText:(NSString *)searchText
{
  _searchTextField.stringValue = searchText.length ? searchText : @"";
}

- (void)getComponentStoreSearchResults:(NSString *)searchText
{
  self.searchText = searchText;

  // Filter search first to determine the appropriate active tab
  [self _filterSearch:self.searchText];

  const DEPatchPickerType activeTab =
    [_vm numberOfResultsForTab:DEPatchPickerTypeLayer] > 0 ? DEPatchPickerTypeLayer : DEPatchPickerTypePatch;
  [self setActiveTab:activeTab];
}

- (void)_configurePatchPickerInView:(DYContainerView *)view
{
  // Configure the root container in DEPatchPickerPopoverStackView
  view.root.direction = DYContainerDirectionVertical;
  view.root.alignment = DYAlignmentLeft;

  if (!_defaultSectionHeaderView) {
    _defaultSectionHeaderView = [DYView new];
    _defaultSectionHeaderViewNode = [DYContainer newWithView:_defaultSectionHeaderView];
    _defaultSectionHeaderViewNode.direction = DYContainerDirectionHorizontal;
    _defaultSectionHeaderViewNode.alignment = DYAlignmentCenter;

    _additionalSectionHeaderContainer = [DYView new];
    _additionalSectionHeaderContainerNode = [DYContainer newWithView:_additionalSectionHeaderContainer];
    _additionalSectionHeaderContainerNode.enable = NO;
  }

  if (!_defaultSectionContentView) {
    _defaultSectionContentView = [DYView new];
    _defaultSectionContentViewNode = [DYContainer newWithView:_defaultSectionContentView];
    _defaultSectionContentViewNode.direction = DYContainerDirectionVertical;
    _defaultSectionContentViewNode.alignment = DYAlignmentLeft;
    _defaultSectionContentViewNode.size = [DYSize W:DYDimension.Grow H:DYDimension.Auto];
  }

  if (!_defaultSectionFooterView) {
    _defaultSectionFooterView = [DYView new];
    _defaultSectionFooterViewNode = [DYContainer newWithView:_defaultSectionFooterView];
    _defaultSectionFooterViewNode.direction = DYContainerDirectionHorizontal;
    _defaultSectionFooterViewNode.alignment = DYAlignmentCenter;
    _defaultSectionFooterViewNode.size = [DYSize W:DYDimension.Grow H:[DYDimension Fixed:kDEPatchPickerFooterHeight]];
  }

  [self _configureSearchBarInView:view];

  [self _configureContentInView:_defaultSectionContentViewNode];
  [self _configureFooterInView:_defaultSectionFooterViewNode];

  [view.root addChild:_defaultSectionContentViewNode];
  [view.root addChild:_defaultSectionFooterViewNode];
}

// Simplified search bar: [Icon/SectionPicker] [SearchField - Full Width]
- (void)_configureSearchBarInView:(DYContainerView *)view
{
  // Create a simple horizontal search bar
  DYView *searchBar = [DYView new];
  DYContainer *searchBarNode = [DYContainer newWithView:searchBar];
  searchBarNode.direction = DYContainerDirectionHorizontal;
  searchBarNode.horizontalSpacing = DYSpacing.Zero;
  searchBarNode.alignment = DYAlignmentLeft;
  searchBarNode.size = [DYSize W:DYDimension.Grow H:[DYDimension Fixed:kDEPatchPickerSearchBarHeight]];
  searchBarNode.paddings = [DYEdgeInsets T:0
                                         R:kDEPatchPickerSearchBarRightPadding
                                         B:0
                                         L:kDEPatchPickerSearchBarLeftPadding];
  searchBar.backgroundColor = [NSColor deWashLightest];
  [view.root addChild:searchBarNode];

  // Add search icon or section picker
  NSImage *const searchGlyph = [NSImage imageWithSystemSymbolName:@"magnifyingglass"
                                         accessibilityDescription:@"Magnifying glass search icon"];
  if (_additionalSections.count > 0) {
    // Section picker for additional sections
    NSArray<NSImage *> *const images = [@[ (searchGlyph ?: [NSImage new]) ]
      arrayByAddingObjectsFromArray:[_additionalSections
                                      map:^id _Nullable(id<DEPatchPickerSectionController> _Nonnull obj) {
                                        if (const id<DEPatchPickerSectionControllerProvidesUI> asProtocol =
                                              DESafeCastToProtocol(obj, DEPatchPickerSectionControllerProvidesUI)) {
                                          return [asProtocol sectionIcon];
                                        }
                                        return nil;
                                      }]];
    _sectionPicker = [DYSegmentedControl segmentedControlWithImages:images
                                                       trackingMode:NSSegmentSwitchTrackingSelectOne
                                                             target:self
                                                             action:@selector(additionalSectionSegmentChanged:)];
    [_sectionPicker setSelectedSegment:0];
    [searchBarNode addChild:[DYNode newWithView:_sectionPicker]];
  } else {
    // Simple search icon
    DYImageView *searchIcon = [DYImageView new];
    searchIcon.imageScaling = NSImageScaleProportionallyUpOrDown;
    searchIcon.image = searchGlyph;
    [searchIcon.image setTemplate:YES];
    DYNode *searchIconNode = [DYNode newWithView:searchIcon];
    searchIconNode.size = [DYSize W:[DYDimension Fixed:kDEPatchPickerSearchIconSize]
                                  H:[DYDimension Fixed:kDEPatchPickerSearchIconSize]];
    [searchBarNode addChild:searchIconNode];
  }

  // Add search field (now grows to fill remaining space)
  _searchTextField = [DEPatchPickerSearchTextField textField];
  [_searchTextField setPlaceholderForTab:_vm.activeTab];
  _searchTextField.delegate = self;
  DYNode *searchFieldNode = [DYNode newWithView:_searchTextField];
  searchFieldNode.size = [DYSize W:DYDimension.Grow H:DYDimension.Auto];
  [searchBarNode addChild:searchFieldNode];

  // Create toggle button for left panel (moved from here)
  _toggleButton = [[DEPatchPickerToggleButtonComponent alloc] initWithPatchPickerType:_vm.activeTab];
  _toggleButton.delegate = self;
  auto __weak weakSelf = self;
  dispatch_async(dispatch_get_main_queue(), ^{
    if (auto strongSelf = weakSelf) {
      strongSelf->_toggleButton.root.enable = strongSelf->_layersEnabled;
    }
  });
}

- (void)_configureContentInView:(DYContainer *)view
{
  // Create content container view
  DYView *content = [DYView new];
  DYContainer *contentNode = [DYContainer newWithView:content];
  contentNode.direction = DYContainerDirectionHorizontal;
  contentNode.size = [DYSize W:DYDimension.Grow H:[DYDimension Fixed:kDEPatchPickerContentHeight]];

  [view addChild:contentNode];

  // Component list view (left side)
  DYView *componentList = [DYView new];
  DYContainer *componentListNode = [DYContainer newWithView:componentList];
  componentListNode.direction = DYContainerDirectionVertical;
  componentListNode.size = [DYSize W:[DYDimension Fixed:kDEPatchPickerCollectionViewItemWidth] H:DYDimension.Grow];

  // Add toggle button at the top of the left panel
  DYView *toggleContainer = [DYView new];
  DYContainer *toggleContainerNode = [DYContainer newWithView:toggleContainer];
  toggleContainerNode.direction = DYContainerDirectionHorizontal;
  toggleContainerNode.alignment = DYAlignmentCenter;
  toggleContainerNode.size = [DYSize W:DYDimension.Grow H:[DYDimension Fixed:kDEPatchPickerSearchBarHeight]];
  toggleContainer.backgroundColor = [NSColor deWashLightest];

  // Center the toggle button within the full width container
  [toggleContainerNode addChild:_toggleButton.root];
  [componentListNode addChild:toggleContainerNode];

  // Add collection view below the toggle button
  _collectionView = [[DEPatchPickerCollectionView alloc] initWithFrame:NSZeroRect];
  _collectionView.delegate = self;
  _collectionView.categoryDelegate = self;

  // Add collection view with remaining height after toggle button
  [componentListNode addChild:_collectionView.root];

  // Add borders
  [componentListNode addChild:[self _rightBorder:kDEPatchPickerBorderSize]];
  [componentListNode addChild:[self _topBorder:kDEPatchPickerBorderSize]];
  [contentNode addChild:componentListNode];

  // Web and component update view (right side)
  DYView *webAndComponentUpdate = [DYView new];
  DYContainer *webAndComponentUpdateNode = [DYContainer newWithView:webAndComponentUpdate];

  webAndComponentUpdateNode.direction = DYContainerDirectionVertical;
  webAndComponentUpdateNode.size = [DYSize W:DYDimension.Grow H:DYDimension.Grow];
  [contentNode addChild:webAndComponentUpdateNode];

  // Web view
  _webView = [[DEPatchPickerInfoContainer alloc] initWithFrame:NSZeroRect];
  [_webView.root addChild:[self _topBorder:kDEPatchPickerBorderSize]];

  _webView.root.size = [DYSize W:DYDimension.Grow H:DYDimension.Grow];

  [webAndComponentUpdateNode addChild:_webView.root];

  // Component update view
  _componentUpdateView = [DYView new];
  _componentUpdateViewNode = [DYContainer newWithView:_componentUpdateView];

  _componentUpdateViewNode.enable = NO; // Start hidden so it doesn't flash on first load.
  _componentUpdateViewNode.size = [DYSize W:DYDimension.Grow H:[DYDimension Fixed:32]];
  _componentUpdateView.backgroundColor = [NSColor deWashLightest];
  [_componentUpdateViewNode addChild:[self _topBorder:kDEPatchPickerBorderSize]];

  // updatesAvailableView contains "Component updates available" and "Review Component Updates":
  //  -----------------------------------------------------------------------------
  // |[Component updates available]                      [Review Component Updates]|
  //  -----------------------------------------------------------------------------
  DYView *updatesAvailableView = [DYView new];
  DYContainer *updatesAvailableViewNode = [DYContainer newWithView:updatesAvailableView];
  updatesAvailableViewNode.direction = DYContainerDirectionHorizontal;
  updatesAvailableViewNode.alignment = DYAlignmentCenter;
  updatesAvailableViewNode.horizontalSpacing = DYSpacing.Between;
  updatesAvailableViewNode.size = [DYSize W:DYDimension.Grow H:DYDimension.Grow];
  updatesAvailableViewNode.paddings = [DYEdgeInsets Horizontal:kDEPatchPickerUpdateViewPadding];

  // Updates available text
  DYLabel *updatesAvailableText = [[DYLabel alloc]
    initWithAttributedString:[[NSAttributedString alloc]
                               initWithString:NSLocalizedString(@"Component updates available",
                                                                @"Description when updates are available")
                                   attributes:@{
                                     NSForegroundColorAttributeName : [NSColor deTextSecondary],
                                   }]];

  DYNode *updatesAvailableTextNode = [DYNode newWithView:updatesAvailableText];
  updatesAvailableTextNode.size = [DYSize W:DYDimension.Auto H:DYDimension.Auto];

  [updatesAvailableViewNode addChild:updatesAvailableTextNode];

  // Review updates text
  DYLabel *reviewUpdatesText =
    [[DYLabel alloc] initWithAttributedString:[[NSAttributedString alloc]
                                                initWithString:NSLocalizedString(@"Review Component Updates",
                                                                                 @"Description for reviewing updates")
                                                    attributes:@{
                                                      NSForegroundColorAttributeName : [NSColor deUIBlack85],
                                                    }]];
  NSClickGestureRecognizer *click = [[NSClickGestureRecognizer alloc] initWithTarget:self
                                                                              action:@selector(updateComponents)];
  [reviewUpdatesText addGestureRecognizer:click];
  DYNode *reviewUpdatesTextNode = [DYNode newWithView:reviewUpdatesText];
  reviewUpdatesTextNode.size = [DYSize W:DYDimension.Auto H:DYDimension.Auto];

  [updatesAvailableViewNode addChild:reviewUpdatesTextNode];

  [_componentUpdateViewNode addChild:updatesAvailableViewNode];

  [webAndComponentUpdateNode addChild:_componentUpdateViewNode];

  // Set up data source
  auto __weak weakSelf = self;
  _ds = [[NSCollectionViewDiffableDataSource alloc]
    initWithCollectionView:_collectionView.collectionView
              itemProvider:^NSCollectionViewItem *_Nullable(
                NSCollectionView *_Nonnull collectionView, NSIndexPath *_Nonnull indexPath, id _Nonnull obj) {
                DEPatchPickerItemModelIdentifier *identifier = DESafeCastToClass(obj, DEPatchPickerItemModelIdentifier);
                return [weakSelf _collectionView:collectionView
                  itemForRepresentedObjectAtIndexPath:indexPath
                                           withItemId:identifier];
              }];
  _ds.supplementaryViewProvider = ^NSView *_Nullable(
    NSCollectionView *_Nonnull collectionView, NSString *_Nonnull kind, NSIndexPath *_Nonnull indexPath)
  {
    return [weakSelf _collectionView:collectionView viewForSupplementaryElementOfKind:kind atIndexPath:indexPath];
  };
}

- (void)_configureFooterInView:(DYContainer *)view
{
  // Create footer container view
  DYView *footerContainerView = [DYView new];
  DYContainer *footerContainerViewNode = [DYContainer newWithView:footerContainerView];
  footerContainerViewNode.direction = DYContainerDirectionHorizontal;
  footerContainerViewNode.alignment = DYAlignmentCenter;
  footerContainerViewNode.size = [DYSize W:DYDimension.Grow H:[DYDimension Fixed:kDEPatchPickerFooterHeight]];
  [view addChild:footerContainerViewNode];

  // Component Store label
  DYView *componentStoreView = [DYView new];
  DYContainer *componentStoreViewNode = [DYContainer newWithView:componentStoreView];
  componentStoreViewNode.size = [DYSize W:[DYDimension Fixed:kDEPatchPickerCollectionViewItemWidth] H:DYDimension.Grow];
  componentStoreView.backgroundColor = [NSColor deWashLight];

  DYLabel *componentStoreLabel = [[DYLabel alloc]
    initWithAttributedString:[[NSAttributedString alloc]
                               initWithString:NSLocalizedString(@"Component Store",
                                                                @"Label for component store button.")
                                   attributes:@{
                                     NSForegroundColorAttributeName : [NSColor deUIBlack85],
                                     NSFontAttributeName : [NSFont fbePatchPickerPopoverComponentStoreFont],
                                   }]];
  DYNode *componentStoreLabelNode = [DYNode newWithView:componentStoreLabel];
  componentStoreLabelNode.margins = [DYEdgeInsets T:kDEPatchPickerComponentStorePaddingTop
                                                  R:0
                                                  B:0
                                                  L:kDEPatchPickerComponentStorePaddingLeft];
  if ([DEComponentStoreManager sharedInstance].componentStoreIsAvailable) {
    [componentStoreViewNode addChild:componentStoreLabelNode];
    componentStoreView.userInteractionEnabled = YES;
    [componentStoreView
      addGestureRecognizer:[[NSClickGestureRecognizer alloc] initWithTarget:self
                                                                     action:@selector(_showComponentStore:)]];
  }
  [componentStoreViewNode addChild:[self _rightBorder:kDEPatchPickerBorderSize]];
  [footerContainerViewNode addChild:componentStoreViewNode];

  // Component Place View (right side)
  DYView *componentPlaceView = [DYView new];
  DYContainer *componentPlaceViewNode = [DYContainer newWithView:componentPlaceView];
  componentPlaceViewNode.direction = DYContainerDirectionHorizontal;
  componentPlaceViewNode.alignment = DYAlignmentRight;
  componentPlaceViewNode.size = [DYSize W:DYDimension.Grow H:DYDimension.Grow];
  // Set the top padding to make the button look more centered.
  // and on Tahoe since views have a heavy corner radius we need to move the button away.
  if (@available(macOS 26.0, *)) {
    componentPlaceViewNode.paddings = [DYEdgeInsets T:3 R:12 B:0 L:0];
  } else {
    componentPlaceViewNode.paddings = [DYEdgeInsets Top:3];
  }

  componentPlaceView.backgroundColor = [NSColor deWashLightest];

  // Delete component button
  _deleteComponentButton = [DYPushButton
    buttonWithTitle:NSLocalizedString(@"Delete Component", @"Label for patch/layer picker delete component button.")
             target:self
             action:@selector(_deleteCurrentComponent:)];
  _deleteComponentButtonNode = [DYNode newWithView:_deleteComponentButton];
  _deleteComponentButtonNode.enable = NO;
  [componentPlaceViewNode addChild:_deleteComponentButtonNode];

  // Replace button
  _replacePatchButton =
    [DYPushButton buttonWithTitle:NSLocalizedString(@"Replace", @"Label for patch/layer picker replace button.")
                           target:self
                           action:@selector(_replaceWithPatch:)];
  _replacePatchButton.keyEquivalent = @"\r";
  _replacePatchButtonNode = [DYNode newWithView:_replacePatchButton];
  _replacePatchButtonNode.enable = _isReplacing;
  [componentPlaceViewNode addChild:_replacePatchButtonNode];

  // Insert button
  _insertPatchButton =
    [DYPushButton buttonWithTitle:NSLocalizedString(@"Insert", @"Label for patch/layer picker insert button.")
                           target:self
                           action:@selector(_insertCurrentPatch:)];
  _insertPatchButton.keyEquivalent = @"\r";
  _insertPatchButtonNode = [DYContainer newWithView:_insertPatchButton];
  _insertPatchButtonNode.enable = !_isReplacing;
  [componentPlaceViewNode addChild:_insertPatchButtonNode];

  [footerContainerViewNode addChild:componentPlaceViewNode];
  [footerContainerViewNode addChild:[self _topBorder:kDEPatchPickerBorderSize]];
}

- (DYNode *)_topBorder:(float)borderWidth
{
  DYView *border = [DYView new];
  border.backgroundColor = [NSColor deUIBlack15];

  DYNode *borderNode = [DYNode newWithView:border];
  borderNode.origin = [DYPosition X:0 Y:0];
  borderNode.size = [DYSize W:DYDimension.Grow H:[DYDimension Fixed:borderWidth]];
  return borderNode;
}

- (DYNode *)_rightBorder:(float)borderWidth
{
  DYView *border = [DYView new];
  border.backgroundColor = [NSColor deUIBlack15];

  DYNode *borderNode = [DYNode newWithView:border];
  borderNode.origin = [DYPosition X:0 Y:0 alignment:DYAlignmentRight];
  borderNode.size = [DYSize W:[DYDimension Fixed:borderWidth] H:DYDimension.Grow];

  return borderNode;
}

- (BOOL)_isIndexPathFirstInCategorylessSection:(NSIndexPath *)indexPath
{
  return indexPath.item == 0 && ![_vm sectionHasCategories:indexPath.section];
}

- (BOOL)_isIndexPathLastInSection:(NSIndexPath *)indexPath
{
  return [_vm numberOfItemsInSection:indexPath.section] == indexPath.item + 1;
}

- (BOOL)_areItemsFiltered
{
  return _searchTextField.stringValue.length > 0;
}

- (void)_showComponentStore:(id)sender
{
  [DEWelcomeWindow showWelcomeWindowComponentStore];
}

- (void)_insertCurrentPatch:(id)sender
{
  [self _invalidateFirstResponder];
  [self _handleSelectionActionWithSender:sender pickerAction:DEPatchPickerActionInsert];
}

- (void)_replaceWithPatch:(id)sender
{
  [self _invalidateFirstResponder];
  [self _handleSelectionActionWithSender:sender pickerAction:DEPatchPickerActionReplace];
}

- (void)_deleteCurrentComponent:(id)sender
{
  if (!_vm.selectedItem) {
    DEReportWarning(@"Somehow selected a nil patch");
    return;
  }
  DEPatchPickerItemModel *item = [_vm patchPickerItemModelFromId:_vm.selectedItem];
  DEPatchLibraryMain *main = item.main;
  if (!main) {
    DEReportWarning(@"Somehow selected a nil patch");
    return;
  }
  [self.delegate patchPickerPopoverController:self
                     didChooseDeleteComponent:main
                                       ofType:_vm.activeTab
                             withSuccessBlock:^{
                               [self _refreshSearch];
                             }];
}

- (BOOL)_canReplacePatchWithMain:(DEPatchLibraryMain *)main
{
  // Prevent replacing the with the same kind of patch.
  if ([_selectedPatchesPrototypes containsObject:main.main.prototype]) {
    return NO;
  }

  // There are some patches with special behaviors that we are not allowing for replacement.
  if ([kDEUnSelectableForReplacement() containsObject:main.main.prototype]) {
    return NO;
  }
  if (main.libraryInfo.specialBehavior == DEPatchLibraryInfoSpecialBehavior::ChooseLiveImageFile ||
      main.libraryInfo.specialBehavior == DEPatchLibraryInfoSpecialBehavior::ChooseImageFile ||
      main.libraryInfo.specialBehavior == DEPatchLibraryInfoSpecialBehavior::ChooseVideoFile) {
    return NO;
  }

  // Is not replacing a virtual sublayer.
  for (NSString *prototype in _selectedPatchesPrototypes) {
    if ([prototype hasPrefix:DEPatchPrototypeVirtualSublayerPrefix]) {
      return NO;
    }
  }

  return YES;
}

- (void)_placePatch:(NSIndexPath *)indexPath action:(DEPatchPickerAction)action
{
  DEPatchPickerItemModel *item = [_vm itemForIndexPath:indexPath];
  if (!item) {
    DEReportWarning(@"Somehow selected a nil patch");
    return;
  }
  [self _placeItemModel:item indexPath:indexPath action:action];
}

- (void)_placeItemModel:(DEPatchPickerItemModel *)item
              indexPath:(NSIndexPath *)indexPath
                 action:(DEPatchPickerAction)action
{
  NSDictionary *analyticsExtraDataFields;

  auto *currentlySelectedPatchInstance =
    [self.delegate patchPickerPopoverControllerDidRequestCurrentlySelectedPatch:self];
  auto *connectedPatches = [self.delegate patchPickerPopoverControllerDidRequestCurrentlySelectedConnectedPatches:self];
  auto *connectedPorts = [self.delegate patchPickerPopoverControllerDidRequestConnectedPorts:self];
  auto *selectedInputPort = [self.delegate patchPickerPopoverControllerDidRequestCurrentlySelectedInputPort:self];
  auto *selectedOutputPort = [self.delegate patchPickerPopoverControllerDidRequestCurrentlySelectedOutputPort:self];
  analyticsExtraDataFields = [_vm getSuggestionsAnalyticsDataForSelectedItemAtIndexPath:indexPath
                                                                      selectedInputPort:selectedInputPort
                                                                     selectedOutputPort:selectedOutputPort
                                                                       connectedPatches:connectedPatches
                                                                         connectedPorts:connectedPorts
                                                         currentlySelectedPatchInstance:currentlySelectedPatchInstance];

  // Notify our patch suggestion logger that we've inserted this patch
  DEPatchSuggestionModel *const patchSuggestion = item.patchSuggestion;
  if (patchSuggestion) {
    [_patchSuggestionsLoggingProvider loggingProviderDidAcceptSuggestion:_patchSuggestionsLoggingContext
                                                        withSearchFilter:_lastSearchFilter
                                                              suggestion:patchSuggestion];
  } else {
    [_patchSuggestionsLoggingProvider
      loggingProviderSelectedPatchToConnectThatWasntSuggestedPatch:_patchSuggestionsLoggingContext
                                                  suggestedPatches:_lastSuggestedPatches
                                                  withSearchFilter:_lastSearchFilter
                                                     selectedPatch:item.main];
  }

  [self _placePatchMain:item.main action:action analyticsExtraDataFields:analyticsExtraDataFields];
}

- (void)_placePatchMain:(DEPatchLibraryMain *)main
                    action:(DEPatchPickerAction)action
  analyticsExtraDataFields:(NSDictionary *)analyticsExtraDataFields
{
  if (!main) {
    DEReportWarning(@"Somehow selected a nil patch");
    return;
  }
  if (action == DEPatchPickerActionReplace && ![self _canReplacePatchWithMain:main]) {
    NSBeep();
    return;
  }
  [self.delegate patchPickerPopoverController:self
                           didPickLibraryMain:main
               suggestedInsertedPortToConnect:[self _getSuggestedPortToConnectWithSelectedPatchLibrary:main]
                     analyticsExtraDataFields:analyticsExtraDataFields
                                       ofType:_vm.activeTab
                                       action:action];
}

- (nullable NSNumber *)_getSuggestedPortToConnectWithSelectedPatchLibrary:(DEPatchLibraryMain *)main
{
  DEPatchInstance *currentlySelectedPatchInstance =
    [self.delegate patchPickerPopoverControllerDidRequestCurrentlySelectedPatch:self];
  if (!currentlySelectedPatchInstance) {
    // If a patch instance was not already selected, this means the user intended to insert a patch
    // without connecting it to anything.
    // Therefore, we don't need to suggest any ports
    return nil;
  }

  DEPatchPickerItemModel *const selectedItem = [_vm itemForIndexPath:_previousIndexPath];
  NSNumber *suggestedInsertedPortTag;
  if (DEPortModel *selectedInputPort =
        [self.delegate patchPickerPopoverControllerDidRequestCurrentlySelectedInputPort:self]) {
    suggestedInsertedPortTag =
      [_patchSuggestionsProvider suggestedOutputPortTagOnOutputPatch:main
                                               toConnectToInputPatch:currentlySelectedPatchInstance
                                                   selectedInputPort:selectedInputPort
                                                          suggestion:selectedItem.patchSuggestion];
  } else if (DEPortModel *selectedOutputPort =
               [self.delegate patchPickerPopoverControllerDidRequestCurrentlySelectedOutputPort:self]) {
    suggestedInsertedPortTag = [_patchSuggestionsProvider suggestInputPortTagOnInputPatch:main
                                                                   toConnectToOutputPatch:currentlySelectedPatchInstance
                                                                       selectedOutputPort:selectedOutputPort
                                                                               suggestion:selectedItem.patchSuggestion];
  } else {
    auto *pairOfSuggestedPortTags =
      [_patchSuggestionsProvider suggestPortTagsForOutputPatch:currentlySelectedPatchInstance
                                         connectedToInputPatch:main
                                                    suggestion:selectedItem.patchSuggestion];
    // In this case, a port wasn't selected. Set the port to be used later in the insertion model
    auto *suggestedOutputPort =
      [currentlySelectedPatchInstance findOutputPortWithTag:[pairOfSuggestedPortTags.first unsignedLongValue]];
    if (suggestedOutputPort) {
      _port = suggestedOutputPort;
      suggestedInsertedPortTag = pairOfSuggestedPortTags.second;
    }
  }

  return suggestedInsertedPortTag;
}

- (void)setDevice:(DEDeviceInfo *)device
{
  _device = device;
  [self _refreshSearchAsync];
}

- (void)setPort:(DEPortModel *)port
{
  _port = port;
  [self _refreshSearchAsync];
}

- (void)setShowHidden:(BOOL)showHidden
{
  _showHidden = showHidden;
  [self _refreshSearchAsync];
}

- (void)_refreshSearchAsync
{
  _needsRefreshSearch = YES;
  auto __weak weakSelf = self;
  dispatch_async(dispatch_get_main_queue(), ^{
    if (auto strongSelf = weakSelf) {
      if (strongSelf->_needsRefreshSearch) {
        [strongSelf _refreshSearch];
        strongSelf->_needsRefreshSearch = NO;
      }
    }
  });
}

- (void)_refreshSearch
{
  [self _refreshSearch:YES];
}

- (void)_refreshSearchWithoutReselect
{
  [self _refreshSearch:YES andSelectFirstItem:NO];
}

- (void)_refreshSearch:(BOOL)needsRedraw
{
  [self _refreshSearch:needsRedraw andSelectFirstItem:YES];
}

- (void)_refreshSearch:(BOOL)needsRedraw andSelectFirstItem:(BOOL)selectFirstItem
{
  [self _filterSearch:self.searchText];

  if (needsRedraw) {
    [self _setSearchCountsAndSelectFirstItem:selectFirstItem];
  }
}

- (void)_filterSearch:(NSString *)filter
{
  filter = filter ?: @"";
  _lastSearchFilter = filter;
  // Our goal here is to build a list of model objects that represent the rows in the table view
  // for the search results. These will include source headers, category headers, and patches.

  const BOOL insertingInComponent = !self.delegate.currentContainerIsRoot;

  // First, get all the patch infos that match our search query.
  NSArray<DEPatchLibraryMain *> *patches = [_patchLibrary patchInfosForSearch:filter
                                                                     withType:DEPatchTypeNormal
                                                                     platform:_device.platform
                                                                         port:_port
                                                                   showHidden:_showHidden
                                                              modelController:_modelController
                                                         insertingInComponent:insertingInComponent];
  NSArray<DEPatchLibraryMain *> *layers = [_patchLibrary patchInfosForSearch:filter
                                                                    withType:DEPatchTypeLayer
                                                                    platform:_device.platform
                                                                        port:_port
                                                                  showHidden:_showHidden
                                                             modelController:_modelController
                                                        insertingInComponent:insertingInComponent];
  // systemLookup must be read on the main thread, so we have to grab it separately now even though we pass the patchLibrary
  DESystemLookup *systemLookup = _patchLibrary.systemLookup;

  NSArray<DEPatchSuggestionModel *> *filteredSuggestedPatches;
  if (!_isReplacing && _patchSuggestionsProvider) {
    // If there are a pair of connected patches, suggest an in-between patch
    auto *connectedPatches =
      [self.delegate patchPickerPopoverControllerDidRequestCurrentlySelectedConnectedPatches:self];
    auto *connectedPorts = [self.delegate patchPickerPopoverControllerDidRequestConnectedPorts:self];
    if (connectedPatches && connectedPorts) {
      filteredSuggestedPatches = [_patchSuggestionsProvider suggestionsBetweenConnectedPatches:connectedPatches
                                                                             andConnectedPorts:connectedPorts
                                                                              withSearchFilter:filter
                                                                                  usingLibrary:_patchLibrary];
    } else {
      // otherwise, suggest a patch for a single selected patch
      DEPatchInstance *selectedPatchInstance =
        [self.delegate patchPickerPopoverControllerDidRequestCurrentlySelectedPatch:self];
      DEPortModel *selectedInputPort =
        [self.delegate patchPickerPopoverControllerDidRequestCurrentlySelectedInputPort:self];
      DEPortModel *selectedOutputPort =
        [self.delegate patchPickerPopoverControllerDidRequestCurrentlySelectedOutputPort:self];
      filteredSuggestedPatches = [_patchSuggestionsProvider suggestionsFromSelectedPatch:selectedPatchInstance
                                                                       selectedInputPort:selectedInputPort
                                                                      selectedOutputPort:selectedOutputPort
                                                                        withSearchFilter:filter
                                                                            usingLibrary:_patchLibrary];
    }
    // Keep track of the patches we just suggested and log that we suggested patches
    _lastSuggestedPatches = filteredSuggestedPatches;
    [_patchSuggestionsLoggingProvider loggingProviderDidSuggestPatches:_patchSuggestionsLoggingContext
                                                      suggestedPatches:_lastSuggestedPatches];
  }

  // Prepare our async sections to see if they want to load data
  NSMutableArray<id<DEPatchPickerAsyncSectionController>> *const asyncControllers = [NSMutableArray new];
  for (id<DEPatchPickerAsyncSectionController> asyncController in _asyncSections) {
    if ([asyncController wantsToProvideResultsForQuery:filter]) {
      [asyncControllers addObject:asyncController];
    }
  }
  const BOOL layersOrPatchesChanged = [_vm loadPatches:patches
                                             forFilter:filter
                                      suggestedPatches:filteredSuggestedPatches
                                             andLayers:layers
                                      withSystemLookup:systemLookup
                              asyncSectionsLoadingData:asyncControllers];
  if (layersOrPatchesChanged) {
    [self _reloadData];
  }
  _itemsLoaded = YES;
}

- (void)_reloadData
{
  DEReportMustFixIfNotMainThread();
  NSArray<DEPatchPickerSectionModel *> *sections = [_vm sectionModels];
  NSDiffableDataSourceSnapshot<DEPatchPickerSectionModel *, DEPatchPickerItemModelIdentifier *> *snapshot =
    [NSDiffableDataSourceSnapshot new];
  [snapshot appendSectionsWithIdentifiers:sections];
  for (int i = 0; i < sections.count; i++) {
    [snapshot appendItemsWithIdentifiers:[_vm itemsForSection:i] intoSectionWithIdentifier:sections[i]];
  }
  [_ds applySnapshot:snapshot animatingDifferences:kDEPatchPickerEnableAnimations];
  self.showResults = [_vm numberOfSections] > 0;
}

- (void)_setSearchCountsAndSelectFirstItem:(BOOL)selectFirstItem
{
  DEReportMustFixIfNotMainThread();
  NSInteger patchesTotal = 0;
  NSInteger layersTotal = 0;
  if ([self _areItemsFiltered] && _vm) {
    patchesTotal = [_vm searchCountForPickerType:DEPatchPickerTypePatch];
    layersTotal = [_vm searchCountForPickerType:DEPatchPickerTypeLayer];
  }
  [_toggleButton setSearchCountsForPatches:patchesTotal layers:layersTotal];
  // This can be called async and our state may have changed.
  // If we're showing a custom section we don't want to select the item here
  if (selectFirstItem && _presentedSectionUI == nil) {
    [self _selectFirstItem];
  }
}

- (void)_updateViewWithCurrentSelection:(nullable DEPatchPickerItemModelIdentifier *)currentSelectedItem
                 previouslySelectedItem:(nullable DEPatchPickerItemModelIdentifier *)prevSelectedItem
{
  if (currentSelectedItem) {
    if (auto *const index = [_vm indexForItem:_vm.selectedItem]) {
      if (![currentSelectedItem isEqual:prevSelectedItem]) {
        [self _applySelectionOnIndexPath:index];
      }
      [_collectionView selectItemAtPathAndScrollToTop:index];
    }
  }
}

- (void)_selectFirstItem
{
  auto prevSelectedItem = _vm.selectedItem;
  [_vm selectFirstItem];
  [self _updateViewWithCurrentSelection:_vm.selectedItem previouslySelectedItem:prevSelectedItem];
  [_collectionView updateEnclosingScrollingView];
}

- (void)_selectFirstItemIfNoneSelected
{
  if (_vm.selectedItem == nil) {
    [self _selectFirstItem];
  }
}

- (void)_selectLastItem
{
  auto prevSelectedItem = _vm.selectedItem;
  [_vm selectLastItem];
  [self _updateViewWithCurrentSelection:_vm.selectedItem previouslySelectedItem:prevSelectedItem];
}

- (BOOL)showResults
{
  return _collectionView.showResults;
}

- (void)setShowResults:(BOOL)showResults
{
  _collectionView.showResults = showResults;
  if (!showResults || !_vm.selectedItem) {
    _vm.selectedItem = nil;
    [_webView clear];
    // Update our delegate that we aren't showing any patch preview
    [self.delegate patchPickerPopoverControllerDeselectedMain:self];
  }
  // If we're loading async data we show a different loading indicator rather than the no results here
  _webView.loadingAsyncResults = _vm.isLoadingAsyncResults;
  auto __weak weakSelf = self;
  dispatch_async(dispatch_get_main_queue(), ^{
    if (auto strongSelf = weakSelf) {
      strongSelf->_insertPatchButtonNode.enable = showResults;
      strongSelf->_insertPatchButtonNode.enable = !strongSelf->_isReplacing;
      strongSelf->_replacePatchButtonNode.enable = showResults;
      strongSelf->_replacePatchButtonNode.enable = strongSelf->_isReplacing;
      strongSelf->_deleteComponentButtonNode.enable =
        !strongSelf->_isReplacing && showResults && [self _selectionIsDocumentComponent];
      [strongSelf.view setNeedsLayout];
      if (strongSelf->_vm.selectedItem) {
        [strongSelf _handleSelectionForIndexPath:[strongSelf->_vm indexForItem:strongSelf->_vm.selectedItem]];
      }
    }
  });
}

- (nonnull NSCollectionViewItem *)_collectionView:(nonnull NSCollectionView *)collectionView
              itemForRepresentedObjectAtIndexPath:(nonnull NSIndexPath *)indexPath
                                       withItemId:(DEPatchPickerItemModelIdentifier *)itemId
{
  DEPatchPickerItemModel *item = [_vm patchPickerItemModelFromId:itemId];
  BOOL selected = [itemId isEqualTo:_vm.selectedItem];
  const BOOL isSuggestion = item.patchSuggestion != nil;
  DEPatchPickerCollectionViewItem *cell =
    DESafeCastToClass([collectionView makeItemWithIdentifier:DEPatchPickerCollectionViewItemIdentifier
                                                forIndexPath:indexPath],
                      DEPatchPickerCollectionViewItem);
  cell.delegate = self;
  [cell reset];
  if (item.staticData) {
    cell.titleText = item.staticData.title;
    cell.subtitleText = item.staticData.subtitle;
  } else {
    if (isSuggestion) {
      cell.titleText = item.patchSuggestion.suggestionTitle;
      cell.subtitleText = item.patchSuggestion.suggestionSubtitle;
    } else {
      cell.titleText = item.info.name;
    }
  }
  // See if this cell is showing a loading indicator.
  // TODO(Stack): This is a little hacky, maybe add a "loadingIndicator" boolean to the item
  BOOL loadingIndicator = DEPatchPickerIsIdentifierLoading(item.identifier);
  cell.isLoadingIndicator = loadingIndicator;
  if (item.info.shortcutString) {
    cell.shortcutKey =
      (DEPreferences.safeKeyboardShortcut ? item.info.shortcutString
                                          : [DEKeyboardHelper removeModifierFlag:NSEventModifierFlagOption
                                                                      fromString:item.info.shortcutString]);
  }
  if (_vm.activeTab == DEPatchPickerTypeLayer) {
    [cell setIconImage:[self _iconImageForItem:item context:DEPreviewContextInsertLayer]
                  size:[DEStyle previewSizeForContext:DEPreviewContextInsertLayer]];
    [cell setIconImageSelected:[self _iconImageForItem:item context:DEPreviewContextInsertLayerSelected]
                          size:[DEStyle previewSizeForContext:DEPreviewContextInsertLayerSelected]];
    [cell setIconImageLocal:[self _iconImageForItem:item context:DEPreviewContextInsertLocalComponent]
                       size:[DEStyle previewSizeForContext:DEPreviewContextInsertLocalComponent]];
    cell.isLocalComponent = DEPatchPrototypeLocalComponent(item.info.prototype);
  }
  if ([self _isIndexPathFirstInCategorylessSection:indexPath]) {
    [cell padForCategorylessSection];
  }
  if ([self isIndexPathFirstInCategory:indexPath]) {
    [cell padForCategory];
  }
  if ([self _isIndexPathLastInSection:indexPath]) {
    [cell padForFooter];
  }
  cell.selected = selected;
  return cell;
}

- (NSImage *)_iconImageForItem:(DEPatchPickerItemModel *)item context:(DEPreviewContext)context
{
  return [NSImage de_imageForPrototype:item.info.prototype
                              platform:item.info.platform
                                system:item.info.system
                                  type:item.info.type
                          systemLookup:item.systemLookup
                             inContext:context
                                 scale:[[NSScreen mainScreen] backingScaleFactor]];
}

- (DYView *)_collectionView:(NSCollectionView *)collectionView
  viewForSupplementaryElementOfKind:(NSCollectionViewSupplementaryElementKind)kind
                        atIndexPath:(NSIndexPath *)indexPath
{
  if (![_vm indexPathExists:indexPath]) {
    return nil;
  }
  if ([kind isEqual:NSCollectionElementKindSectionHeader]) {
    DEPatchPickerCollectionViewHeader *header =
      DESafeCastToClass([collectionView makeSupplementaryViewOfKind:NSCollectionElementKindSectionHeader
                                                     withIdentifier:DEPatchPickerCollectionViewHeaderIdentifier
                                                       forIndexPath:indexPath],
                        DEPatchPickerCollectionViewHeader);
    header.sectionText = [_vm sectionForIndexPath:indexPath];
    return header;
  } else if ([kind isEqual:DEPatchPickerCollectionElementKindFooter]) {
    return DESafeCastToClass([collectionView makeSupplementaryViewOfKind:DEPatchPickerCollectionElementKindFooter
                                                          withIdentifier:DEPatchPickerCollectionViewFooterIdentifier
                                                            forIndexPath:indexPath],
                             DEPatchPickerCollectionViewFooter);
  } else if ([kind isEqual:DEPatchPickerCollectionElementKindCategory]) {
    DEPatchPickerCollectionViewCategory *category =
      DESafeCastToClass([collectionView makeSupplementaryViewOfKind:DEPatchPickerCollectionElementKindCategory
                                                     withIdentifier:DEPatchPickerCollectionViewCategoryIdentifier
                                                       forIndexPath:indexPath],
                        DEPatchPickerCollectionViewCategory);
    category.categoryText = [_vm categoryForIndexPath:indexPath];
    return category;
  }
  return nil;
}

- (void)_handleSelectionForIndexPath:(NSIndexPath *)indexPath
{
  if (!indexPath || ![_vm indexPathExists:indexPath]) {
    // No-op if our old selection is no longer valid
    return;
  }
  DEPatchPickerItemModel *item = [_vm itemForIndexPath:indexPath];
  if (item == nil) {
    return;
  }
  DEPatchLibraryMain *main = item.main;
  DEPatchLibraryInfo *info = main.libraryInfo;

  auto __weak weakSelf = self;
  dispatch_async(dispatch_get_main_queue(), ^{
    if (auto strongSelf = weakSelf) {
      strongSelf->_deleteComponentButtonNode.enable =
        !strongSelf->_isReplacing && [self _itemRepresentsDocumentComponent:item];
      strongSelf->_replacePatchButton.enabled = [self _canReplacePatchWithMain:main];
      [strongSelf.view setNeedsLayout];
    }
  });

  // Render all component variants based on prop scripts
  BOOL imagesReadyForDisplay = [_parser renderComponentVariants:info
                                                   patchLibrary:_patchLibrary
                                                modelController:_modelController
                                                         device:_device];

  // Render all pixelcloud posts
  BOOL pixelcloudLinksReadyForDisplay = [_parser renderPixelcloudPosts:info];

  [_webView updateWithLibraryInfo:info
                         patchType:DEPatchTypeFromDEPatchPickerType(_vm.activeTab)
                      patchLibrary:_patchLibrary
             imagesReadyForDisplay:imagesReadyForDisplay
    pixelcloudLinksReadyForDisplay:pixelcloudLinksReadyForDisplay
                    pixelcloudURLs:_parser.pixelcloudURLs
                            device:_device];

  _componentUpdateViewNode.enable = [self.delegate doesPatchHaveUpgrade:main.main];

  // Check if this is a suggestion - either from the regular Suggested section or from an async AI section
  BOOL isPatchSuggestion = [_vm indexPathIsFromSuggestionSection:indexPath];
  if (!isPatchSuggestion) {
    // Also check if this is from an async AI suggestion section
    id<DEPatchPickerAsyncSectionController> asyncController = [_vm asyncControllerForSection:indexPath.section];
    isPatchSuggestion = asyncController != nil;
  }

  [self.delegate patchPickerPopoverController:self
                          changedSelectedMain:main
                            isPatchSuggestion:isPatchSuggestion
               suggestedInsertedPortToConnect:[self _getSuggestedPortToConnectWithSelectedPatchLibrary:main]];
}

- (void)updateComponents
{
  [self.delegate patchPickerPopoverControllerUpdateComponents];
}

- (void)insertTheCurrentPatchBeingInserted
{
  [self _invalidateFirstResponder];
  [self _placePatch:_previousIndexPath action:_isReplacing ? DEPatchPickerActionReplace : DEPatchPickerActionInsert];
}

- (void)_invalidateFirstResponder
{
  // if we try to update the focus based on the insertion, the fact that the search field may may be the first
  // responder which prevents focus changes from applying.  So we make sure to make the window the first
  // responder before continuing here.  For example, without this we cannot auto-focus editing the name of
  // a Wireless Broadcaster on insertion.
  [self.view.window makeFirstResponder:nil];
}

- (void)_handleSelectionActionWithSender:(id)sender
{
  [self _handleSelectionActionWithSender:sender
                            pickerAction:_isReplacing ? DEPatchPickerActionReplace : DEPatchPickerActionInsert];
}

- (void)_handleSelectionActionWithSender:(id)sender pickerAction:(DEPatchPickerAction)action
{
  if (!_vm.selectedItem) {
    NSBeep();
    return;
  }
  NSIndexPath *const indexPath = [_ds indexPathForItemIdentifier:_vm.selectedItem];
  if (!indexPath) {
    NSBeep();
    return;
  }
  if (id<DEPatchPickerAsyncSectionController> controller = [_vm asyncControllerForSection:indexPath.section]) {
    // Ok, here we want to delegate to our section controller to handle this item
    // This *may* delegate back to inserting a patch with the section picker API.
    [controller handleSelectionForItemAtIndex:indexPath.item];
    return;
  }
  // We can ignore the indexPath passed here, since in order for double click to work
  // the item must be selected first. So we prefer to call the regular insertion entry-points directly and avoid extra indexPath handling.
  [self _invalidateFirstResponder];
  [self _placePatch:[_vm indexForItem:_vm.selectedItem] action:action];
}

#pragma mark - NSCollectionViewDelegateFlowLayout

- (NSSize)collectionView:(NSCollectionView *)collectionView
                  layout:(NSCollectionViewLayout *)collectionViewLayout
  sizeForItemAtIndexPath:(NSIndexPath *)indexPath
{
  DEPatchPickerItemModel *const model = [_vm itemForIndexPath:indexPath];
  NSUInteger height = (model.patchSuggestion.suggestionSubtitle != nil || model.staticData.subtitle != nil)
    ? kDEPatchPickerCollectionViewItemHeightWithSubtitle
    : kDEPatchPickerCollectionViewItemHeight;
  if ([self _isIndexPathFirstInCategorylessSection:indexPath]) {
    height += kDEPatchPickerCollectionViewItemInCategorylessSectionMarginTop;
  }
  if ([self isIndexPathFirstInCategory:indexPath]) {
    height += kDEPatchPickerCollectionViewCategoryHeight;
  }
  if ([self _isIndexPathLastInSection:indexPath]) {
    height += kDEPatchPickerCollectionViewFooterHeight;
  }
  return NSMakeSize(kDEPatchPickerCollectionViewItemWidth, height);
}

- (void)_applySelectionOnIndexPath:(NSIndexPath *)indexPath
{
  NSMutableSet<DEPatchPickerItemModelIdentifier *> *reloadIds = [NSMutableSet set];
  if (_vm.selectedItem && [_ds indexPathForItemIdentifier:_vm.selectedItem] != nil) {
    [reloadIds addObject:_vm.selectedItem];
  }
  _previousIndexPath = indexPath;
  [self.view.window makeFirstResponder:_searchTextField];
  _vm.selectedItem = [_vm itemIdForIndexPath:indexPath];
  if (_vm.selectedItem) {
    [reloadIds addObject:_vm.selectedItem];
  }
  [self _handleSelectionForIndexPath:indexPath];

  if (reloadIds.count) {
    auto snapshot = _ds.snapshot;
    [snapshot reloadItemsWithIdentifiers:reloadIds.allObjects];
    [_ds applySnapshot:snapshot animatingDifferences:kDEPatchPickerEnableAnimations];
  }
}

- (BOOL)_selectionIsDocumentComponent
{
  auto *const selectedItem = _vm.selectedItem;
  if (!selectedItem) {
    return NO;
  }

  auto *const selectedIndexPath = [_vm indexForItem:selectedItem];
  if (!selectedIndexPath) {
    return NO;
  }

  auto *const item = [_vm itemForIndexPath:selectedIndexPath];
  return [self _itemRepresentsDocumentComponent:item];
}

- (BOOL)_itemRepresentsDocumentComponent:(DEPatchPickerItemModel *)item
{
  return [item.info.pickerSource isEqualToString:DEPatchLibraryLocalComponentSourceName];
}

#pragma mark - NSCollectionViewDelegate

- (void)collectionView:(nonnull NSCollectionView *)collectionView
  didSelectItemsAtIndexPaths:(NSSet<NSIndexPath *> *)indexPaths
{
  NSIndexPath *indexPath = indexPaths.anyObject;
  if (!indexPath) {
    return;
  }
  NSCollectionViewItem *const rawItem = [collectionView itemAtIndexPath:indexPath];
  DEPatchPickerCollectionViewItem *item = DESafeCastToClass(rawItem, DEPatchPickerCollectionViewItem);
  if (!item) {
    DEReportWarning(
      @"Picker tried to select item at index path %@ but got an unexpected or nil cell: %@", indexPath, rawItem);
    return;
  }
  // Don't allow loading cells to be selected ever
  if (item.isLoadingIndicator) {
    return;
  }
  if (item.view.frame.origin.y - collectionView.enclosingScrollView.contentView.bounds.origin.y <
        kDEPatchPickerCollectionViewHeaderHeight &&
      (indexPath.section < _previousIndexPath.section ||
       (indexPath.section == _previousIndexPath.section && indexPath.item < _previousIndexPath.item))) {
    [collectionView scrollToItemsAtIndexPaths:indexPaths scrollPosition:NSCollectionViewScrollPositionTop];
    CGRect bounds = collectionView.enclosingScrollView.contentView.bounds;
    bounds.origin.y -= kDEPatchPickerCollectionViewHeaderHeight;
    if ([_vm categoryForIndexPath:indexPath] == nil) {
      bounds.origin.y -= kDEPatchPickerScrollSnapOffset;
    }
    collectionView.enclosingScrollView.contentView.bounds = bounds;
  }

  // No need to do anything else if the item is already selected.
  if (_previousIndexPath == indexPath) {
    return;
  }

  [self _applySelectionOnIndexPath:indexPath];
}

#pragma mark - DEPatchPickerCollectionViewItemDelegate

- (void)onDoubleClick:(NSIndexPath *)indexPath
{
  [self _handleSelectionActionWithSender:self];
}

#pragma mark - DEPatchPickerCollectionViewCategoryDelegate

- (BOOL)isIndexPathFirstInCategory:(NSIndexPath *)indexPath
{
  return [_vm categoryForIndexPath:indexPath] != nil;
}

#pragma mark - NSTextFieldDelegate

- (void)controlTextDidChange:(NSNotification *)notification
{
  [self _refreshSearch:YES andSelectFirstItem:YES];
}

- (BOOL)control:(NSControl *)control textView:(NSTextView *)textView doCommandBySelector:(SEL)commandSelector
{
  if (commandSelector == @selector(moveUp:) || commandSelector == @selector(moveDown:)) {
    if (!_vm.selectedItem) {
      return NO;
    }
    NSIndexPath *indexPath = [_vm indexForItem:_vm.selectedItem];
    if (!indexPath) {
      return NO;
    }
    if (indexPath.section == 0 && indexPath.item == 0 && commandSelector == @selector(moveUp:)) {
      [self _selectLastItem];
      return YES;
    } else if ((indexPath.section == [_vm numberOfSections] - 1) &&
               (indexPath.item == [_vm numberOfItemsInSection:indexPath.section] - 1) &&
               commandSelector == @selector(moveDown:)) {
      [self _selectFirstItem];
      return YES;
    }
    return [_collectionView sendAction:commandSelector from:control];
  } else if (commandSelector == @selector(insertNewline:)) {
    NSEventModifierFlags specialFlags =
      (NSEventModifierFlagShift | NSEventModifierFlagCommand | NSEventModifierFlagControl | NSEventModifierFlagOption);

    NSEventModifierFlags eventMask = [NSApp currentEvent].modifierFlags;
    BOOL modifierMaskContainsSpecialMask = ((eventMask & specialFlags) != 0);

    if (!modifierMaskContainsSpecialMask && _vm.selectedItem) {
      // We only want to select on return key if there is user is not holding any special modifier keys
      [self _handleSelectionActionWithSender:textView];
    }
    return YES;
  } else if (commandSelector == @selector(insertNewlineIgnoringFieldEditor:)) {
    _toggleButton.tab = DEPatchPickerTypePatch;
    _showHidden = NSApp.currentEvent.shiftIsDown;
    [self _refreshSearch];
    return YES;
  } else if (commandSelector == @selector(cancelOperation:)) {
    [self.delegate patchPickerPopoverControllerCancelled:self];
    return YES;
  } else if (commandSelector == @selector(insertTab:)) {
    [self jumpToNextTab];
    return YES;
  } else if (commandSelector == @selector(insertBacktab:)) {
    [self jumpToPreviousTab];
    return YES;
  }
  return NO;
}

- (void)jumpToNextTab
{
  DEPatchPickerType nextTab = (DEPatchPickerType)(([self activeTab] + 1) % _vm.numberOfTabs);
  [self setActiveTab:nextTab];
}

- (void)jumpToPreviousTab
{
  DEPatchPickerType previousTab = (DEPatchPickerType)(([self activeTab] + _vm.numberOfTabs - 1) % _vm.numberOfTabs);
  [self setActiveTab:previousTab];
}

#pragma mark - DEPatchPickerToggleButtonComponentDelegate

- (void)patchPickerToggleDidChange:(DEPatchPickerToggleButtonComponent *)toggleButton newTab:(DEPatchPickerType)newTab
{
  _vm.activeTab = newTab;
  [_searchTextField setPlaceholderForTab:newTab];
  [self _reloadData];
  auto __weak weakSelf = self;
  dispatch_async(dispatch_get_main_queue(), ^{
    [weakSelf _selectFirstItem];
  });
  [self.delegate patchPickerPopoverController:self didChangeTab:newTab];
}

#pragma mark - DEPatchInfoDescriptionParserDelegate

- (void)_handleRefreshSelected
{
  if (_needsRefreshSelected) {
    if (_vm.selectedItem) {
      [self _handleSelectionForIndexPath:[_vm indexForItem:_vm.selectedItem]];
    }
    _needsRefreshSelected = NO;
  }
}

- (void)refreshSelected
{
  _needsRefreshSelected = YES;
  auto __weak weakSelf = self;
  dispatch_async(dispatch_get_main_queue(), ^{
    [weakSelf _handleRefreshSelected];
  });
}

#pragma mark - Sections

- (id<DEPatchPickerSectionController>)_sectionForSelectedAdditionalSegment:(NSUInteger)segment
{
  // Remove one here since the first segment is for the search icon/default section
  return _additionalSections[segment - 1];
}

- (void)additionalSectionSegmentChanged:(NSSegmentedControl *)sender
{
  [self _switchToSegmentAtIndex:sender.selectedSegment];
}

- (void)_switchToSegmentAtIndex:(NSUInteger)index
{
  DSetterReturnIfSameValue((NSInteger)_lastSelectedSection, (NSInteger)index);
  _lastSelectedSection = index;
  _sectionPicker.selectedSegment = index;
  const BOOL isSearchSection = index == 0;
  [_presentedSectionUI sectionWillDisappear];
  [self _resetCustomUIState];
  if (isSearchSection) {
    [_delegate patchPickerDidSwitchToDefaultSections];
    [self _setDefaultUIHidden:NO];
    [_presentedSectionUI sectionDidDisappear];
    // Update our insertion state
    [self _selectFirstItemIfNoneSelected];
    [self _handleSelectionForIndexPath:_previousIndexPath];
    // Make sure our search field is focused when we tap the icon
    [_searchTextField becomeFirstResponder];
  } else {
    [_presentedSectionUI sectionDidDisappear];
    const id<DEPatchPickerSectionController> currentSection = [self _sectionForSelectedAdditionalSegment:index];
    _presentedSectionUI = DESafeCastToProtocol(currentSection, DEPatchPickerSectionControllerProvidesUI);
    [_delegate patchPickerDidSwitchToAdditionalSection:currentSection];
    [self _setDefaultUIHidden:YES];
    [self _prepareUIForAdditionalSection:_presentedSectionUI];
  }
}

- (void)_setDefaultUIHidden:(BOOL)hidden
{
  _defaultSectionFooterViewNode.enable = !hidden;
  _defaultSectionContentViewNode.enable = !hidden;
  _defaultSectionHeaderViewNode.enable = !hidden;
  _additionalSectionHeaderContainerNode.enable = hidden;
}

- (void)_prepareUIForAdditionalSection:(id<DEPatchPickerSectionControllerProvidesUI>)uiSection
{
  [uiSection sectionWillAppear];
  _additionalSectionHeaderView = [uiSection customHeaderView];
  if (_additionalSectionHeaderView) {
    DYNode *_additionalSectionHeaderViewNode = [DYNode newWithView:_additionalSectionHeaderView];
    _additionalSectionHeaderViewNode.size = _additionalSectionHeaderContainerNode.size;

    [_additionalSectionHeaderContainerNode addChild:_additionalSectionHeaderViewNode];
  }
  const CGSize constrainedSize = _defaultSectionContentView.bounds.size;
  DYView *contentView = [uiSection customContentViewWithConstrainedSize:constrainedSize];
  if (contentView) {
    DYContainer *contentContainer = [DYContainer newWithView:contentView];
    contentContainer.size = [DYSize W:DYDimension.Grow
                                    H:[DYDimension.Grow withMaxValue:contentView.bounds.size.height]];

    _additionalSectionContentView = contentView;
    [self.view.root addChild:contentContainer];
  }
  _additionalSectionFooterView = [uiSection customFooterView];
  if (_additionalSectionFooterView) {
    DYContainer *footerContainer = [DYContainer newWithView:_additionalSectionFooterView];
    footerContainer.direction = DYContainerDirectionHorizontal;
    footerContainer.alignment = DYAlignmentCenter;
    footerContainer.size = [DYSize W:DYDimension.Grow H:[DYDimension Fixed:kDEPatchPickerFooterHeight]];
    [self.view.root addChild:[DYNode newWithView:_additionalSectionFooterView]];
  }
  [self setPreferredContentSize:{kDEPatchPickerWidth,
                                 kDEPatchPickerHeight - (constrainedSize.height - contentView.bounds.size.height)}];
  [uiSection sectionDidAppear];
}

- (void)_resetCustomUIState
{
  [_additionalSectionHeaderView removeFromSuperview];
  _additionalSectionHeaderView = nil;
  [_additionalSectionFooterView removeFromSuperview];
  _additionalSectionFooterView = nil;
  [_additionalSectionContentView removeFromSuperview];
  _additionalSectionContentView = nil;
  [self setPreferredContentSize:{kDEPatchPickerWidth, kDEPatchPickerHeight}];
}

#pragma mark - DEPatchPickerAsyncSectionPickerInterface

- (void)reloadDataForSection:(id<DEPatchPickerAsyncSectionController>)section
{
  [_vm provideResults:section.sectionItems ?: @[] forAsyncSection:section];
  // In the case we load results after no data we should make sure something is selected
  if (!_vm.selectedItem) {
    [_vm selectFirstItem];
    if (_vm.selectedItem) {
      if (NSIndexPath *const indexPath = [_vm indexForItem:_vm.selectedItem]) {
        [self _handleSelectionForIndexPath:indexPath];
      }
    }
  }
  [self _reloadData];
}

- (void)insertOrReplacePatchWithPrototype:(NSString *)prototype
                               forSection:(id<DEPatchPickerAsyncSectionController>)section
                                itemIndex:(NSUInteger)itemIndex
{
  NSIndexPath *const indexPath = [_vm indexPathForAsyncSection:section itemIndex:itemIndex];
  if (!indexPath) {
    return;
  }
  DEPatchLibraryMain *const main = [_patchLibrary defaultMainForPrototype:prototype];
  if (!main) {
    return;
  }
  // Our delegate expects an item here, but since this won't interop with the collection
  // view we can use our +transientItem helper to make a short-lived item for insertion.
  DEPatchPickerItemModel *const itemToInsert = [DEPatchPickerItemModel transientItemForInsertingPrototype:prototype
                                                                                              libraryMain:main];
  [self _placeItemModel:itemToInsert
              indexPath:indexPath
                 action:_isReplacing ? DEPatchPickerActionReplace : DEPatchPickerActionInsert];
}

- (nullable DEPatchLibraryMain *)defaultMainForPrototype:(NSString *)prototype
{
  return [_patchLibrary defaultMainForPrototype:prototype];
}

- (NSString *)documentIdentifier
{
  return _editorInterface.documentIdentifier;
}

- (NSString *)previousDocumentIdentifier
{
  return _editorInterface.previousDocumentIdentifier;
}

- (NSString *)pixelcloudCode
{
  return _editorInterface.pixelcloudShortCode;
}

#pragma mark - NSTouchBarDelegate

- (void)patchPickerDidPickRecentPatch:(DYPushButton *)sender
{
  DEPatchType patchType = DEPatchTypeFromDEPatchPickerType(_vm.activeTab);
  DEPatchLibraryMain *main =
    [_patchLibrary defaultMainForPrototype:[DEPatchLibrary recentPrototypesOfType:patchType][sender.tag]];
  const auto action = _isReplacing ? DEPatchPickerActionReplace : DEPatchPickerActionInsert;
  [self _placePatchMain:main action:action analyticsExtraDataFields:@{}];
}

- (int)numberOfCommonPatches
{
  switch (_vm.activeTab) {
    case DEPatchPickerTypePatch:
      return 3;
    case DEPatchPickerTypeLayer:
      return 4;
    default:
      return 0;
  }
}

- (NSString *)prototypeForCommonPatchAtIndex:(NSInteger)index
{
  switch (_vm.activeTab) {
    case DEPatchPickerTypePatch:
      switch (index) {
        case 0:
          return DEPatchPrototypeSwitch;
        case 1:
          return DEPatchPrototypeTransition;
        case 2:
          return DEPatchPrototypeSpringAnimation;
        default:
          return nil;
      }
    case DEPatchPickerTypeLayer:
      switch (index) {
        case 0:
          return DEPatchPrototypeLayerGroup;
        case 1:
          return DEPatchPrototypeHitArea;
        case 2:
          return DEPatchPrototypeTextLayer;
        case 3:
          return DEPatchPrototypeRectangleLayer;
        default:
          return nil;
      }
    default:
      return nil;
  }
}

- (void)patchPickerDidPickCommonPatch:(DYPushButton *)sender
{
  DEPatchLibraryMain *main = [_patchLibrary defaultMainForPrototype:[self prototypeForCommonPatchAtIndex:sender.tag]];
  const auto action = _isReplacing ? DEPatchPickerActionReplace : DEPatchPickerActionInsert;
  [self _placePatchMain:main action:action analyticsExtraDataFields:@{}];
}

- (NSTouchBar *)makeTouchBar
{
  NSTouchBar *bar = [NSTouchBar new];
  bar.delegate = self;
  NSString *commonIdentifier;
  NSString *recentsIdentifier;
  switch (_vm.activeTab) {
    case DEPatchPickerTypePatch:
      bar.customizationIdentifier = kDEPatchPickerCustomizationIdentifier;
      commonIdentifier = kDECommonPatchesTouchBarIdentifier;
      recentsIdentifier = kDERecentPatchesTouchBarIdentifier;
      break;
    case DEPatchPickerTypeLayer:
      bar.customizationIdentifier = kDELayerPickerCustomizationIdentifier;
      commonIdentifier = kDECommonLayersTouchBarIdentifier;
      recentsIdentifier = kDERecentLayersTouchBarIdentifier;
      break;
    default:
      break;
  }
  NSMutableArray *identifiers = [NSMutableArray array];
  int count = [self numberOfCommonPatches];
  if (recentsIdentifier) {
    [identifiers addObject:recentsIdentifier];
  }
  [identifiers addObject:NSTouchBarItemIdentifierOtherItemsProxy];
  bar.defaultItemIdentifiers = identifiers;
  NSMutableArray *customIdentifiers = [identifiers mutableCopy];
  for (int i = 0; i < count; i++) {
    [customIdentifiers addObject:[NSString stringWithFormat:@"%@.%d", commonIdentifier, i]];
  }
  [customIdentifiers addObject:NSTouchBarItemIdentifierCharacterPicker];
  [customIdentifiers addObject:NSTouchBarItemIdentifierFlexibleSpace];
  bar.customizationAllowedItemIdentifiers = customIdentifiers;
  return bar;
}

- (NSString *)commonPatchPrototypeForIdentifier:(NSTouchBarItemIdentifier)identifier
{
  if ([identifier hasPrefix:kDECommonPatchesTouchBarIdentifier] ||
      [identifier hasPrefix:kDECommonLayersTouchBarIdentifier]) {
    NSInteger index =
      [identifier componentsSeparatedByCharactersInSet:[NSCharacterSet characterSetWithCharactersInString:@"."]]
        .lastObject.integerValue;
    return [self prototypeForCommonPatchAtIndex:index];
  }
  return nil;
}

- (NSTouchBarItem *)touchBar:(NSTouchBar *)touchBar makeItemForIdentifier:(NSTouchBarItemIdentifier)identifier
{
  if ([identifier hasPrefix:kDECommonPatchesTouchBarIdentifier] ||
      [identifier hasPrefix:kDECommonLayersTouchBarIdentifier]) {
    NSInteger index =
      [identifier componentsSeparatedByCharactersInSet:[NSCharacterSet characterSetWithCharactersInString:@"."]]
        .lastObject.integerValue;
    DEPatchLibraryInfo *info = [_patchLibrary patchInfoForPrototype:[self prototypeForCommonPatchAtIndex:index]];
    NSCustomTouchBarItem *item = [[NSCustomTouchBarItem alloc] initWithIdentifier:identifier];
    item.customizationLabel = _isReplacing
      ? [NSString stringWithFormat:NSLocalizedString(@"Insert %1$@", @"Patch Insert Touchbar label"), info.name]
      : [NSString
          stringWithFormat:NSLocalizedString(@"Replace with %1$@", @"Patch Replace With Touchbar label"), info.name];
    DYPushButton *button = [DYPushButton buttonWithTitle:info.name
                                                  target:self
                                                  action:@selector(patchPickerDidPickCommonPatch:)];
    button.tag = index;
    item.view = button;
    return item;
  } else if ([identifier isEqualToString:kDERecentPatchesTouchBarIdentifier] ||
             [identifier isEqualToString:kDERecentLayersTouchBarIdentifier]) {
    NSArray *prototypesToSkip = [touchBar.itemIdentifiers map:^id(NSTouchBarItemIdentifier otherIdentifier) {
      return [self commonPatchPrototypeForIdentifier:otherIdentifier];
    }];

    __block int skipped = 0;
    DEPatchType patchType = DEPatchTypeFromDEPatchPickerType(_vm.activeTab);
    NSArray *recents = [[DEPatchLibrary recentPrototypesOfType:patchType]
      mapObjects:^id(NSString *prototype, NSUInteger idx, BOOL *stop) {
        if (idx == NUM_RECENT_ITEMS + skipped) {
          *stop = YES;
          return nil;
        }
        if ([prototypesToSkip containsObject:prototype]) {
          skipped++;
          return nil;
        }

        DEPatchLibraryInfo *info = [_patchLibrary patchInfoForPrototype:prototype];
        if (info == nil || [info.tags containsObject:@"hidden"]) {
          skipped++;
          return nil;
        }

        NSCustomTouchBarItem *item = [[NSCustomTouchBarItem alloc]
          initWithIdentifier:[NSString stringWithFormat:@"%@.%lu", identifier, (unsigned long)idx]];
        NSButton *button = [NSButton buttonWithTitle:info.name
                                              target:self
                                              action:@selector(patchPickerDidPickRecentPatch:)];
        button.tag = idx;
        item.view = button;
        return item;
      }];
    NSGroupTouchBarItem *group = [NSGroupTouchBarItem groupItemWithIdentifier:identifier items:recents];
    group.customizationLabel = @"Recent Items";
    return group;
  }
  return nil;
}

@end
