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

#import "DEWelcomeWindowCollectionContentVC.h"

#import <DEReportObjC/DEReportObjC.h>
#import <DYDesktop/DYLabel.h>
#import <DYDesktop/DYProgressIndicator.h>
#import <DYDesktop/DYPushButton.h>
#import <DYLayout/DYLayout.h>
#import <EditorLib/DENotificationStyleView.h>
#import <EditorLibSwift/EditorLibSwift-Swift.h>
#import <EditorRemodel/DEWelcomeWindowItem.h>
#import <EditorUtils/NSBundle+ImageLoading.h>
#import <Inspector/DEFilterPillBar.h>
#import <OrigamiStyles/NSColor+DEColors.h>
#import <OrigamiStyles/NSFont+DEFonts.h>
#import <Utils/DAdapterOperation.h>
#import <Utils/DESafeAccess.h>
#import <Utils/DRunLoopObserver.h>
#import <Utils/NSArray+DAdditions.h>
#import <Utils/NSOperationQueue+DAdditions.h>
#import <WelcomeWindowCore/DEWelcomeWindowContentAvailability.h>
#import <WelcomeWindowCore/DEWelcomeWindowFilteredContentVM.h>

#import "DEWelcomeWindowComponentStoreWifiPromptViewController.h"
#import "DEWelcomeWindowTabItemVC.h"

typedef NS_ENUM(NSUInteger, DEWelcomeWindowViewState) {
  DEWelcomeWindowItemsState,
  DEWelcomeWindowCorporateCertificateRenewState,
  DEWelcomeWindowNoInternetConnectionState,
  DEWelcomeWindowGenericErrorState,
};

@interface DEWelcomeWindowCollectionContentVC () <NSCollectionViewDelegate,
                                                  NSCollectionViewDelegateFlowLayout,
                                                  DEFilterPillBarDelegate,
                                                  DEWelcomeWindowComponentStoreWifiPromptViewControllerDelegate,
                                                  NSSearchFieldDelegate>
@property (nonatomic, readonly) DYContainer *root;
@end

@implementation DEWelcomeWindowCollectionContentVC {
  DYView *_mainView;
  DYNode *_progressIndicator;
  DYNode *_corporateCertificateRenew;
  DYNode *_renewCertificateBtnNode;
  DYPushButton *_renewCertificateButton;
  DYNode *_genericError;
  DYNode *_noInternetConnection;
  DYNode *_scrollNode;
  NSCollectionView *_collectionView;
  DEFilterPillBar *_filterBar;
  DYContainer *_placeholderFilter;
  BOOL _viewReady;
  DEWelcomeWindowComponentStoreWifiPromptViewController *_noWifiPromptViewController;
  DYNode *_noWifiNode;
  DEWelcomeWindowViewState _state;
  NSString *_selectLibraryIDOnNextReload;
}

- (instancetype)initWithVM:(__kindof DEWelcomeWindowFilteredContentVM *)vm
{
  self = [super initWithNibName:nil bundle:nil];
  if (!self) {
    return nil;
  }

  _viewModel = vm;
  _viewReady = NO;

  [self _configureViewModel];

  if (_viewModel.availabilityChecker) {
    _noWifiPromptViewController = [[DEWelcomeWindowComponentStoreWifiPromptViewController alloc] initWithDelegate:self];
  }

  return self;
}

- (void)loadView
{
  _mainView = [DYView new];
  _root = [DYContainer newWithView:_mainView];
  self.view = [DYView new];
  [self.view addSubview:_mainView];
}

- (void)viewDidLayout
{
  [super viewDidLayout];
  const CGSize s = self.view.frame.size;
  _root.size = [DYSize fromCGSize:s];
  [_root setNeedsLayout];
  auto __weak weakSelf = self;
  [DRunLoopObserver performOnNextRunloop:^{
    if (auto strongSelf = weakSelf) {
      [strongSelf->_collectionView.collectionViewLayout invalidateLayout];
    }
  }];
}

- (void)_configureViewModel
{
  auto __weak weakSelf = self;
  [_viewModel setFetchCompletionBlock:^(BOOL success) {
    if (success) {
      dispatch_async(dispatch_get_main_queue(), ^{
        [weakSelf _reloadData];
      });
    }
  }];
}

- (void)_createFilterBarWithFilters:(NSArray<NSString *> *)filters
{
  _filterBar = [[DEFilterPillBar alloc] initWithTitles:filters];
  _filterBar.delegate = self;
  DYNode *node = [DYNode newWithView:_filterBar];
  node.size = [DYSize Same:DYDimension.Grow];
  [_placeholderFilter addChild:node];
}

- (void)_reloadCollectionView
{
  auto section = @(0); // We just have one section for everything.

  auto snapshot = [NSDiffableDataSourceSnapshot<NSNumber *, DEWelcomeWindowItem *> new];
  [snapshot appendSectionsWithIdentifiers:@[ section ]];
  [snapshot appendItemsWithIdentifiers:_viewModel.items intoSectionWithIdentifier:section];

  // NOTE: the value of animations is relatively low because many of the filters don't have common items
  // and overall the animation part has been causing from crashes to visual bugs.
  [_viewModel.ds applySnapshot:snapshot animatingDifferences:NO];

  [_collectionView.collectionViewLayout invalidateLayout];
  [_collectionView.enclosingScrollView.documentView scrollPoint:NSZeroPoint];
}

- (void)_reloadData
{
  if (_viewModel.items.count) {
    if (!_viewModel.availabilityChecker) {
      [self showViewForState:DEWelcomeWindowItemsState];
    }
    if (_viewReady) {
      [self _reloadCollectionView];
      if (_filterBar == nil) {
        [self _createFilterBarWithFilters:_viewModel.filters];
      }
      if (_selectLibraryIDOnNextReload) {
        [self showComponentLibraryWithIdentifier:_selectLibraryIDOnNextReload];
        _selectLibraryIDOnNextReload = nil;
      }
    }
  }
}

- (void)viewDidLoad
{
  self.root.alignment = DYAlignmentLeft;
  self.root.direction = DYContainerDirectionVertical;

  DYProgressIndicator *spinner = [DYProgressIndicator new];
  spinner.controlSize = NSControlSizeRegular;
  spinner.style = NSProgressIndicatorStyleSpinning;
  [spinner sizeToFit];
  [spinner startAnimation:self];
  _progressIndicator = [DYNode newWithView:spinner];
  _progressIndicator.size = [DYSize Same:DYDimension.Auto];
  _progressIndicator.origin = [DYPosition X:0 Y:0 alignment:DYAlignmentCenter];

  [self.root addChild:_progressIndicator];

  _placeholderFilter = [DYContainer newWithView:[DYView new]];
  _placeholderFilter.alignment = DYAlignmentLeft;
  _placeholderFilter.enable = NO;
  _placeholderFilter.margins = [DYEdgeInsets Left:40];
  _placeholderFilter.size = [DYSize W:[DYDimension Fixed:672.] H:[DYDimension Fixed:24.]];

  [self.root addChild:_placeholderFilter];

  DEWelcomeWindowComponentFlowLayout *flowLayout =
    [[DEWelcomeWindowComponentFlowLayout alloc] initWithItemSize:_viewModel.cellSize
                                                     lineSpacing:_viewModel.verticalSpacing
                                                 wantsSeparators:_viewModel.wantsSeparators];

  _collectionView = [NSCollectionView new];
  _collectionView.delegate = self;
  _collectionView.collectionViewLayout = flowLayout;
  _collectionView.focusRingType = NSFocusRingTypeNone;
  _collectionView.allowsMultipleSelection = NO;
  _collectionView.allowsEmptySelection = YES;
  _collectionView.selectable = YES;
  _collectionView.backgroundColors = @[ [NSColor deWashLightest] ];
  [_viewModel registerAsDataSource:_collectionView];

  NSScrollView *scrollView = [NSScrollView new];
  scrollView.documentView = _collectionView;
  scrollView.automaticallyAdjustsContentInsets = NO;
  scrollView.contentInsets = NSEdgeInsetsMake(0, 0, 32, 0);
  scrollView.drawsBackground = NO;

  _scrollNode = [DYNode newWithView:(id<DYViewProtocol>)scrollView];
  _scrollNode.margins = [DYEdgeInsets Top:16];
  _scrollNode.size = [DYSize W:DYDimension.Grow H:DYDimension.Grow];
  _scrollNode.enable = NO;

  [self.root addChild:_scrollNode];

  if (_viewModel.availabilityChecker) {
    _renewCertificateButton = [DYPushButton
      buttonWithTitle:NSLocalizedString(@"Renew", @"Button label for opening the renew certificate wiki page")
               target:self
               action:@selector(_renewCertificateButtonPressed:)];
    _renewCertificateButton.appearance = [NSAppearance appearanceNamed:NSAppearanceNameAqua];
    _renewCertificateButton.keyEquivalent = @"\r";
    _renewCertificateButton.bezelStyle = NSBezelStyleRounded;
    _renewCertificateBtnNode = [DYNode newWithView:_renewCertificateButton];
    _renewCertificateBtnNode.size = [DYSize W:[DYDimension Fixed:109] H:DYDimension.Auto];
    _corporateCertificateRenew = [self
      _createViewWithHeader:NSLocalizedString(@"Renew Internal Certificate", nil)
                    subtext:
                      NSLocalizedString(
                        @"In order to view and install the latest libraries created by the community, please renew your internal certificate.",
                        nil)
                 buttonNode:_renewCertificateBtnNode];
    [self.root addChild:_corporateCertificateRenew];

    _genericError = [self
      _createViewWithHeader:NSLocalizedString(@"Component Store Unavailable", nil)
                    subtext:
                      NSLocalizedString(
                        @"An error occurred while connecting to the Component Store. Check your internet connection and try again. If the issue continues, please contact the Origami Team.",
                        nil)
                 buttonNode:[self _createRetryButtonNode]];
    [self.root addChild:_genericError];

    _noInternetConnection = [self
      _createViewWithHeader:NSLocalizedString(@"Connect to the Internet", nil)
                    subtext:
                      NSLocalizedString(
                        @"An error occurred while connecting to the Component Store. Check your internet connection and try again. If the issue continues, please contact the Origami Team.",
                        nil)
                 buttonNode:[self _createRetryButtonNode]];
    [self.root addChild:_noInternetConnection];

    _noWifiNode = [DYNode newWithView:(id<DYViewProtocol>)_noWifiPromptViewController.view];
    _noWifiNode.size = [DYSize fromCGSize:_noWifiPromptViewController.view.frame.size];
    _noWifiNode.origin = [DYPosition X:0 Y:-30 alignment:DYAlignmentBottom];
    _noWifiNode.enable = NO;
    [self.root addChild:_noWifiNode];
  }

  [self showViewForState:DEWelcomeWindowItemsState];
}

- (DYNode *)_createRetryButtonNode
{
  auto *retryButton = [DYPushButton buttonWithTitle:NSLocalizedString(@"Try Again", nil)
                                             target:self
                                             action:@selector(_fetch)];
  retryButton.appearance = [NSAppearance appearanceNamed:NSAppearanceNameAqua];
  retryButton.keyEquivalent = @"\r";
  retryButton.bezelStyle = NSBezelStyleRounded;

  DYNode *node = [DYNode newWithView:retryButton];
  node.size = [DYSize W:[DYDimension Fixed:109] H:DYDimension.Auto];
  return node;
}

- (DYNode *)_createViewWithHeader:(NSString *)header subtext:(NSString *)subtext buttonNode:(DYNode *)buttonNode
{
  DYContainer *container = [DYContainer newWithView:[DYView new]];
  container.alignment = DYAlignmentCenter;
  container.direction = DYContainerDirectionVertical;
  container.paddings = [DYEdgeInsets T:0. R:220. B:60. L:220.];
  container.size = [DYSize Same:DYDimension.Grow];
  container.enable = NO;

  NSMutableParagraphStyle *paragraphStyle = [NSMutableParagraphStyle new];
  paragraphStyle.alignment = NSTextAlignmentCenter;

  NSString *text = [[NSString alloc] initWithFormat:@"%@ \n\n %@", header, subtext];
  NSMutableAttributedString *attString =
    [[NSMutableAttributedString alloc] initWithString:text
                                           attributes:@{
                                             NSFontAttributeName : [NSFont fbeComponentStoreSubHeaderFont],
                                             NSForegroundColorAttributeName : [NSColor deTextPrimary],
                                             NSParagraphStyleAttributeName : [paragraphStyle copy]
                                           }];

  NSRange headerRange = [attString.string rangeOfString:header];
  [attString setAttributes:@{
    NSFontAttributeName : [NSFont fbeComponentStoreHeaderFont],
    NSForegroundColorAttributeName : [NSColor deTextPrimary],
    NSParagraphStyleAttributeName : [paragraphStyle copy]
  }
                     range:headerRange];

  DYLabel *label = [[DYLabel alloc] initWithAttributedString:attString];

  DYNode *headerNode = [DYNode newWithView:label];
  headerNode.size = [DYSize W:DYDimension.Auto H:DYDimension.Auto];
  [container addChild:headerNode];
  [container addChild:buttonNode];

  return container;
}

- (NSString *)stringFromEnum:(DEWelcomeWindowViewState)state
{
  switch (state) {
    case DEWelcomeWindowItemsState:
      return @"DEWelcomeWindowItemsState";
    case DEWelcomeWindowCorporateCertificateRenewState:
      return @"DEWelcomeWindowCorporateCertificateRenewState";
    case DEWelcomeWindowGenericErrorState:
      return @"DEWelcomeWindowGenericErrorState";
    case DEWelcomeWindowNoInternetConnectionState:
      return @"DEWelcomeWindowNoInternetConnectionState";
    default:
      DEReportMustFix(@"Unexpected DEWelcomeWindowViewState.");
      break;
  }
}

- (void)showViewForState:(DEWelcomeWindowViewState)state
{
  if (id<DEWelcomeWindowContentAvailabilityChecker> const availabilityChecker = _viewModel.availabilityChecker) {
    if (_state != state) {
      _state = state;
      [availabilityChecker logViewState:[self stringFromEnum:_state]];
    }

    _corporateCertificateRenew.enable = (state == DEWelcomeWindowCorporateCertificateRenewState);

    _genericError.enable = (state == DEWelcomeWindowGenericErrorState);

    _noInternetConnection.enable = (state == DEWelcomeWindowNoInternetConnectionState);
  }

  _placeholderFilter.enable = (state == DEWelcomeWindowItemsState);
  _progressIndicator.enable = NO;
  _scrollNode.enable = (state == DEWelcomeWindowItemsState);

  [self.root setNeedsLayout];
}

- (void)viewWillAppear
{
  [super viewWillAppear];
  [self _fetch];
  [_noWifiPromptViewController resetInternetNotification];
}

- (void)_processAvailability:(DEWelcomeWindowContentAvailability)availability
{
  switch (availability) {
    case DEWelcomeWindowContentAvailabilityCertificateRenewalRequired: {
      [self showViewForState:DEWelcomeWindowCorporateCertificateRenewState];
      break;
    }
    case DEWelcomeWindowContentAvailabilityNoInternetConnection: {
      if (_viewModel.items.count) {
        [self _presentNoWifiPrompt];
      } else {
        [self showViewForState:DEWelcomeWindowNoInternetConnectionState];
      }
      break;
    }
    case DEWelcomeWindowContentAvailabilityGenericError: {
      [self showViewForState:DEWelcomeWindowGenericErrorState];
      break;
    }
    case DEWelcomeWindowContentAvailabilityAvailable: {
      [self _fetchAndShowWelcomeWindowItemsState];
      break;
    }
    default:
      break;
  }
}

- (void)_fetch
{
  id<DEWelcomeWindowContentAvailabilityChecker> const availabilityChecker = _viewModel.availabilityChecker;
  if (!availabilityChecker) {
    // Refetch anytime it will appear.
    [_viewModel fetch];
    return;
  }

  auto __weak weakSelf = self;
  [availabilityChecker checkAvailabilityWithCompletionOnMainQueue:^(DEWelcomeWindowContentAvailability availability) {
    [weakSelf _processAvailability:availability];
  }];
}

- (void)_presentNoWifiPrompt
{
  _noWifiNode.enable = YES;
  [_noWifiPromptViewController present];
}

- (void)_fetchAndShowWelcomeWindowItemsState
{
  [_viewModel fetch];
  [self showViewForState:DEWelcomeWindowItemsState];
}

- (void)viewDidAppear
{
  [super viewDidAppear];

  if (!_viewReady) {
    _viewReady = YES;
    [self _reloadData];
  }
}

- (void)showComponentLibraryWithIdentifier:(NSString *)libraryIdentifier
{
  // If not ready, then record to select once the library is loaded.
  if (!_viewReady) {
    _selectLibraryIDOnNextReload = libraryIdentifier;
    return;
  }

  DEWelcomeWindowItem *const welcomeWindowItemForLibrary = [_viewModel.items
    de_firstObjectPassingTest:^BOOL(DEWelcomeWindowItem *_Nonnull item, NSUInteger idx, BOOL *_Nonnull stop) {
      __block BOOL isMatching = NO;

      [item matchTemplate:nil
                component:^(DEWelcomeWindowComponentModel *_Nonnull model) {
                  isMatching = [model.libraryID isEqualToString:libraryIdentifier];
                }];

      return isMatching;
    }];

  if (!welcomeWindowItemForLibrary) {
    DEReportMustFix(
      @"Could not find a library with identifier: %@. View model items: %@", libraryIdentifier, _viewModel.items);
    return;
  }

  [_viewModel processItemSelection:welcomeWindowItemForLibrary];
}

#pragma mark - NSCollectionViewDelegate

- (void)collectionView:(NSCollectionView *)collectionView didSelectItemsAtIndexPaths:(NSSet<NSIndexPath *> *)indexPaths
{
  if (self.view.window.firstResponder == _collectionView) {
    const auto indexPath = indexPaths.anyObject;
    [_viewModel processItemSelection:_viewModel.items[indexPath.item]];
    [_collectionView deselectItemsAtIndexPaths:indexPaths];
  }
}

- (void)collectionView:(NSCollectionView *)collectionView
             didEndDisplayingItem:(NSCollectionViewItem *)item
  forRepresentedObjectAtIndexPath:(NSIndexPath *)indexPath
{
  // Try to get off the collection view item to get the proper item.
  DEWelcomeWindowItem *viewModelItem = [_viewModel itemForCollectionViewItem:item];
  // Fallback to getting out of the items using the index path.
  if (viewModelItem == nil && indexPath.item < _viewModel.items.count) {
    viewModelItem = _viewModel.items[indexPath.item];
  }

  if (viewModelItem) {
    [_viewModel didEndDisplayingItem:viewModelItem];
  }
}

#pragma mark - NSCollectionViewDelegateFlowLayout

- (NSSize)collectionView:(NSCollectionView *)collectionView
                  layout:(NSCollectionViewLayout *)collectionViewLayout
  sizeForItemAtIndexPath:(NSIndexPath *)indexPath
{
  DEWelcomeWindowComponentFlowLayout *const flowLayout = (DEWelcomeWindowComponentFlowLayout *)collectionViewLayout;
  const NSEdgeInsets insets = flowLayout.sectionInset;
  const CGFloat minimumSpacing = flowLayout.minimumInteritemSpacing;
  const CGFloat contentWidth = CGRectGetWidth(collectionView.frame) - (insets.left + insets.right);

  // Dynamically stretch the cells horizontally to fill all available space
  CGSize itemSize = _viewModel.cellSize;
  const CGFloat itemsPerRow = floorf(contentWidth / (itemSize.width + minimumSpacing));
  itemSize.width = floorf((contentWidth - (minimumSpacing * (itemsPerRow - 1))) / itemsPerRow);
  return itemSize;
}

#pragma mark - DEPillBarDelegate

- (void)filterPillBar:(nonnull DEFilterPillBar *)pillBar
       filterSelected:(nonnull NSString *)title
              atIndex:(NSUInteger)index
{
  _viewModel.currentFilter = index;
  [self _reloadCollectionView];
}

#pragma mark - Search handling

- (void)setSearchTextAndReloadView:(NSString *)searchText
{
  // Filter the items based on the search text
  if ([_viewModel respondsToSelector:@selector(setSearchText:)]) {
    [_viewModel setSearchText:searchText];
  }

  if (_viewReady) {
    // Reload the collection view to show filtered results
    [self _reloadCollectionView];
  }
}

- (void)updateSearchTextWithoutSync:(NSString *)searchText
{
  [self setSearchTextAndReloadView:searchText];

  // Update the search field in the tab item view controller if available
  id rootNavigator = _viewModel.rootNavigator;
  if ([rootNavigator isKindOfClass:[DEWelcomeWindowTabItemVC class]]) {
    DEWelcomeWindowTabItemVC *tabItemVC = (DEWelcomeWindowTabItemVC *)rootNavigator;
    tabItemVC.searchField.stringValue = searchText;
  }
}

// This is called when the user types in the search field
// We need to update the view model with the search text
// (which will filter the items based on the search text)
// and reload the collection view to show the filtered results
- (void)updateSearchText:(NSString *)searchText
{
  [self setSearchTextAndReloadView:searchText];

  // Notify the delegate that a search was performed
  if (self.syncSearchDelegate) {
    [self.syncSearchDelegate collectionViewController:self syncSearchText:searchText];
  }
}

#pragma mark - NSButton actions

- (void)_renewCertificateButtonPressed:(id)sender
{
  _renewCertificateButton.title = @"";
  _renewCertificateButton.bordered = NO;
  _renewCertificateButton.wantsLayer = YES;
  _renewCertificateButton.layer.backgroundColor = NSColor.clearColor.CGColor;
  NSProgressIndicator *const progressIndicator = [[NSProgressIndicator alloc] initWithFrame:CGRectMake(50, 20, 20, 20)];
  [progressIndicator setStyle:NSProgressIndicatorStyleSpinning];
  progressIndicator.indeterminate = YES;
  [_renewCertificateButton addSubview:progressIndicator];
  [progressIndicator startAnimation:nil];

  auto __weak weakSelf = self;
  [_viewModel.availabilityChecker renewCertificateWithCompletion:^() {
    if (auto strongSelf = weakSelf) {
      strongSelf->_renewCertificateBtnNode.enable = NO;
    }
  }];
}

- (void)topButtonClicked
{
  [self _fetch];
}

@end
