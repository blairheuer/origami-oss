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

#import "DEPatchGraphNavigationBarView.h"

#import <DEReportObjC/DEReportObjC.h>
#import <DYDesktop/DYImageView.h>
#import <DYDesktop/DYLabel.h>
#import <DYDesktop/DYPushButton.h>
#import <DYDesktop/DYTextField.h>
#import <DYDesktop/DYView.h>
#import <DYLayout/DYLayout.h>
#import <DesktopUIUtils/NSImage+Color.h>
#import <EditorAnalytics/DEFalcoAnalytics.h>
#import <EditorLib/DYLoopIndexFieldNode.h>
#import <Model/DEPatchGraphSearchQuery.h>
#import <OrigamiStyles/DEColor.h>
#import <OrigamiStyles/NSColor+DEColors.h>
#import <OrigamiStyles/NSFont+DEFonts.h>
#import <DiamondPreferences/DEPreferences.h>
#import <Utils/DESafeAccess.h>
#import <Utils/DSetterDefines.h>
#import <Utils/NSEvent+DAdditions.h>

NS_ASSUME_NONNULL_BEGIN

NSString *const kPatchGraphSearchFilterCategoryInteractionsString = @"Interactions";
NSString *const kPatchGraphSearchFilterCategoryLayerOutputsString = @"Layer outputs";
NSString *const kPatchGraphSearchFilterCategoryPropertiesString = @"Properties";
NSString *const kPatchGraphSearchFilterCategoryLayerString = @"Layer\u003A";

@interface DEPatchGraphNavigationBarView () <NSTextFieldDelegate, DYLoopIndexFieldNodeDelegate, DESearchFieldDelegate>
@end

@implementation DEPatchGraphNavigationBarView {
  DEView *_bottomLineView;

  DYView *_rootView;
  DYContainer *_root;

  DYContainer *_leftSideNode;
  DYView *_contextView;
  DYContainer *_contextNode;
  DYLabel *_contextNameView;
  DYNode *_mainMessageNode;
  DYLabel *_mainMessageView;
  DYLoopIndexFieldNode *_loopIndexFieldNode;

  DYContainer *_rightSideNode;
  DYNode *_patchInsertionNode;
  DYNode *_searchFieldNode;
  DESearchField *_searchTextField;
  DYNode *_searchPreviousButtonNode;
  DYPushButton *_prevButton;
  DYPushButton *_nextButton;
  DYPushButton *_doneButton;
  DYNode *_searchNextButtonNode;
  DYNode *_doneButtonNode;
  DYNode *_searchButtonNode;
  DYContainer *_searchButtonContainer;

  NSString *_containerName;
  BOOL _containerIsInstance;

  NSUInteger _searchResultCount;
  NSUInteger _searchResultIndex;

  NSMutableArray<NSNumber *> *_filterCategories;
  NSMenu *_searchMenu;

  BOOL _isSearching;
  BOOL _hasFocus;
}

static DYPushButton *_navBarButtonWithBorder(BOOL bordered)
{
  DYPushButton *button = [DYPushButton new];
  [button setButtonType:NSButtonTypeMomentaryLight];
  if (deColorEnabled()) {
    button.showsBorderOnlyWhileMouseInside = YES;
    [button setBezelStyle:NSBezelStyleRecessed];
  } else {
    button.bordered = NO;
  }

  if (bordered) {
    button.wantsLayer = YES;
    button.layer.cornerRadius = 4.;
    button.layer.borderColor = deColorOr([DEColor backgroundDarkenSecondary], [NSColor deUIWhite80]).CGColor;
    button.layer.borderWidth = (1. / NSScreen.mainScreen.backingScaleFactor);
  }
  return button;
}

- (instancetype)init
{
  self = [super initWithFrame:NSZeroRect];
  if (self) {
    auto *const symbolConfig = [NSImageSymbolConfiguration configurationWithPointSize:16.
                                                                               weight:NSFontWeightRegular
                                                                                scale:NSImageSymbolScaleSmall];

    _filterCategories = [NSMutableArray new];

    _bottomLineView = [DEView new];
    _bottomLineView.backgroundColor = deColorOr([NSColor quaternaryLabelColor], [NSColor deUIBlack05]);
    [self addSubview:_bottomLineView];

    self.backgroundColor = deColorOr([DEColor backgroundPatchGraph], [NSColor fbePathBarBackground]);

    _rootView = [DYView new];
    _root = [DYContainer newWithView:_rootView];
    _root.direction = DYContainerDirectionHorizontal;
    _root.horizontalSpacing = [DYSpacing Between];
    _root.alignment = DYAlignmentLeft;
    _root.paddings = [DYEdgeInsets Horizontal:8];
    [self addSubview:_rootView];

    // Left Side
    {
      auto *const leftSideView = [DYView new];
      _leftSideNode = [DYContainer newWithView:leftSideView];
      _leftSideNode.direction = DYContainerDirectionHorizontal;
      _leftSideNode.alignment = DYAlignmentCenter;
      _leftSideNode.horizontalSpacing = [DYSpacing Fixed:6.];
      [_root addChild:_leftSideNode];

      // Context
      {
        _contextView = [DYView new];
        _contextView.wantsLayer = YES;
        _contextView.layer.borderWidth = (1. / NSScreen.mainScreen.backingScaleFactor);
        _contextView.layer.cornerRadius = 2.;
        _contextNode = [DYContainer newWithView:_contextView];
        _contextNode.enable = NO;
        _contextNode.direction = DYContainerDirectionHorizontal;
        _contextNode.alignment = DYAlignmentCenter;
        [_leftSideNode addChild:_contextNode];

        auto *const imgView = [DYImageView new];
        imgView.image = deColorTint(
          [NSImage imageNamed:@"Icon-Gear-Breadcrumb"], [DEColor iconPurple], [NSColor fbePathBarTextColor]);
        auto *const imgNode = [DYNode newWithView:imgView];
        [_contextNode addChild:imgNode];

        _contextNameView = [[DYLabel alloc] initWithAttributedString:[NSAttributedString new]];
        auto *const nameNode = [DYNode newWithView:_contextNameView];
        [_contextNode addChild:nameNode];

        // HACK: The text seems to align further to the right than it should, so this
        // hack shifts it back but then adds back the space with padding on container.
        // Need to figure out if this is an issue with the layout code.
        nameNode.margins = [DYEdgeInsets Left:-2.];
        _contextNode.paddings = [DYEdgeInsets Right:1];
      }

      // Main Message
      {
        _mainMessageView = [[DYLabel alloc] initWithAttributedString:[NSAttributedString new]];
        _mainMessageNode = [DYNode newWithView:_mainMessageView];
        _mainMessageNode.enable = NO;
        [_leftSideNode addChild:_mainMessageNode];
      }

      // Loop Index
      {
        _loopIndexFieldNode = [DYLoopIndexFieldNode new];
        _loopIndexFieldNode.delegate = self;
        _loopIndexFieldNode.enable = NO;
        [_leftSideNode addChild:_loopIndexFieldNode];

        [self setContainerLoopIndex:0 loopCount:1];
      }
    }

    // Right Side
    {
      auto *const rightSideView = [DYView new];
      _rightSideNode = [DYContainer newWithView:rightSideView];
      _rightSideNode.direction = DYContainerDirectionHorizontal;
      _rightSideNode.alignment = DYAlignmentCenter;
      _rightSideNode.horizontalSpacing = [DYSpacing Fixed:6.];
      [_root addChild:_rightSideNode];

      // Patch insertion button
      {
        DYFloat marginBottom = 0;
        auto *const patchInsertionButton = _navBarButtonWithBorder(NO);
        if (deColorEnabled()) {
          patchInsertionButton.image = [[NSImage imageWithSystemSymbolName:@"plus" accessibilityDescription:@"plus"]
            imageWithSymbolConfiguration:symbolConfig];
          patchInsertionButton.contentTintColor = [DEColor backgroundDarkenSecondary];
        } else {
          auto *const image = [NSImage imageNamed:@"PatchInsertion-Plus"];
          image.size = (NSSize) {.width = 22, .height = 22};
          patchInsertionButton.image = image;
          patchInsertionButton.alphaValue = 0.8;
          marginBottom = 3;
        }
        patchInsertionButton.toolTip = NSLocalizedString(@"Insert Patch \u0028\u2325\u23CE\u0029", nil);
        patchInsertionButton.target = self;
        patchInsertionButton.action = @selector(patchInsertionButtonClicked:);
        _patchInsertionNode = [DYNode newWithView:patchInsertionButton];
        _patchInsertionNode.margins = [DYEdgeInsets T:0 R:10 B:marginBottom L:0];
        [_rightSideNode addChild:_patchInsertionNode];
      }

      // Search field
      {
        _searchTextField = [[DESearchField alloc] initWithIsLayerSearch:NO];
        _searchTextField.searchField.delegate = self;
        _searchTextField.viewDelegate = self;
        _searchMenu = [self _createSearchMenu];
        [_searchTextField setSearchMenu:_searchMenu];
        _searchFieldNode = [DYNode newWithView:_searchTextField];
        _searchFieldNode.enable = NO;
        const DYFloat height = deColorEnabled() ? 22 : 20;
        _searchFieldNode.size = [DYSize W:[DYDimension Fixed:500] H:[DYDimension Fixed:height]];
        [_rightSideNode addChild:_searchFieldNode];
      }

      _searchButtonContainer = [DYContainer newWithView:[DYView new]];
      _searchButtonContainer.direction = DYContainerDirectionHorizontal;
      _searchButtonContainer.alignment = DYAlignmentLeft;
      _searchButtonContainer.size = [DYSize W:DYDimension.Auto H:DYDimension.Auto];
      [_rightSideNode addChild:_searchButtonContainer];

      // Search previous button
      {
        _prevButton = _navBarButtonWithBorder(YES);
        _prevButton.layer.maskedCorners = kCALayerMinXMaxYCorner | kCALayerMinXMinYCorner;

        if (deColorEnabled()) {
          _prevButton.image =
            [[NSImage imageWithSystemSymbolName:@"chevron.left"
                       accessibilityDescription:@"chevron.left"] imageWithSymbolConfiguration:symbolConfig];
          _prevButton.contentTintColor = [DEColor backgroundDarkenSecondary];
        } else {
          _prevButton.image = [NSImage imageNamed:@"PathBar-Chevron-Left"];
        }
        _prevButton.target = self;
        _prevButton.action = @selector(searchPreviousButtonClicked:);
        _prevButton.enabled = NO;
        _searchPreviousButtonNode = [DYNode newWithView:_prevButton];
        _searchPreviousButtonNode.size = [DYSize W:[DYDimension Fixed:29] H:[DYDimension Fixed:20]];
        _searchPreviousButtonNode.enable = NO;
        [_searchButtonContainer addChild:_searchPreviousButtonNode];
      }

      // Search next button
      {
        _nextButton = _navBarButtonWithBorder(YES);
        _nextButton.layer.maskedCorners = kCALayerMaxXMaxYCorner | kCALayerMaxXMinYCorner;

        if (deColorEnabled()) {
          _nextButton.image =
            [[NSImage imageWithSystemSymbolName:@"chevron.right"
                       accessibilityDescription:@"chevron.right"] imageWithSymbolConfiguration:symbolConfig];
          _nextButton.contentTintColor = [DEColor backgroundDarkenSecondary];
        } else {
          _nextButton.image = [NSImage imageNamed:@"PathBar-Chevron"];
        }
        _nextButton.target = self;
        _nextButton.action = @selector(searchNextButtonClicked:);
        _nextButton.enabled = NO;
        _searchNextButtonNode = [DYNode newWithView:_nextButton];
        _searchNextButtonNode.size = [DYSize W:[DYDimension Fixed:29] H:[DYDimension Fixed:20]];
        _searchNextButtonNode.enable = NO;
        [_searchButtonContainer addChild:_searchNextButtonNode];
      }

      // Search done button
      {
        _doneButton = _navBarButtonWithBorder(YES);
        _doneButton.attributedTitle = [[NSAttributedString alloc]
          initWithString:NSLocalizedString(@"Done", nil)
              attributes:@ {
                NSFontAttributeName : (deColorEnabled() ? [NSFont labelFontOfSize:13] : [NSFont fbePathBarFont]),
                NSForegroundColorAttributeName : deColorOr([DEColor textBlack], [NSColor whiteColor]),
              }];
        _doneButton.target = self;
        _doneButton.action = @selector(doneButtonClicked:);
        _doneButtonNode = [DYNode newWithView:_doneButton];
        _doneButtonNode.size = [DYSize W:DYDimension.Auto H:[DYDimension Fixed:20]];
        _doneButtonNode.enable = NO;
        [_rightSideNode addChild:_doneButtonNode];
      }

      // Search button
      {
        auto *const searchButton = _navBarButtonWithBorder(NO);
        if (deColorEnabled()) {
          auto *const searchIconSymbolConfig =
            [NSImageSymbolConfiguration configurationWithPointSize:12.
                                                            weight:NSFontWeightMedium
                                                             scale:NSImageSymbolScaleMedium];
          searchButton.image = [[NSImage imageWithSystemSymbolName:@"magnifyingglass"
                                          accessibilityDescription:@"magnifyingglass"]
            imageWithSymbolConfiguration:searchIconSymbolConfig];
          searchButton.contentTintColor = [DEColor backgroundDarkenSecondary];
        } else {
          searchButton.image = [NSImage imageNamed:@"PathBar-Search"];
          searchButton.alphaValue = 0.8;
        }
        searchButton.target = self;
        searchButton.action = @selector(searchButtonClicked:);
        _searchButtonNode = [DYNode newWithView:searchButton];
        [_rightSideNode addChild:_searchButtonNode];
      }
    }
  }
  return self;
}

- (void)layout
{
  [super layout];

  _contextView.layer.borderColor = deColorOr([DEColor strokePurple], [NSColor deUIWhite40]).CGColor;
  _nextButton.layer.borderColor = deColorOr([DEColor backgroundDarkenSecondary], [NSColor deUIWhite80]).CGColor;
  _prevButton.layer.borderColor = deColorOr([DEColor backgroundDarkenSecondary], [NSColor deUIWhite80]).CGColor;
  _doneButton.layer.borderColor = deColorOr([DEColor backgroundDarkenSecondary], [NSColor deUIWhite80]).CGColor;

  const CGSize size = self.frame.size;

  // Hairline border at bottom of navigation bar.
  const CGFloat hairlineHeight = 1;
  _bottomLineView.frame = NSMakeRect(0, size.height - hairlineHeight, size.width, hairlineHeight);

  _root.size = [DYSize fromCGSize:NSMakeSize(size.width, size.height - hairlineHeight)];
}

- (void)setContainerName:(NSString *)componentName isInstance:(BOOL)isInstance
{
  _containerName = [componentName copy];
  _containerIsInstance = isInstance;
  [self _updateComponentContext];
}

- (void)clearContainerContext
{
  _containerName = nil;
  // _containerIsInstance ignored when _containerName is nil
  [self _updateComponentContext];
}

- (void)setIsSearching:(BOOL)isSearching hasFocus:(BOOL)hasFocus
{
  if (_isSearching == isSearching && _hasFocus == hasFocus) {
    return;
  }
  _isSearching = isSearching;
  _hasFocus = hasFocus;

  _patchInsertionNode.enable = !_isSearching;
  _searchFieldNode.enable = _isSearching;
  _searchPreviousButtonNode.enable = _isSearching;
  _searchNextButtonNode.enable = _isSearching;
  _doneButtonNode.enable = _isSearching;
  _searchButtonNode.enable = !_isSearching;

  if (_isSearching) {
    // Focus search field whenever search starts. Dispatch async because the search node will be
    // actually shown on the next frame after DYLayout pass, so setting now would be a no-op.
    auto __weak weakSelf = self;
    dispatch_async(dispatch_get_main_queue(), ^{
      if (auto strongSelf = weakSelf) {
        if (strongSelf->_hasFocus) {
          strongSelf->_searchTextField.state = DEActiveSearch;
        } else {
          [strongSelf->_searchTextField hideFocusRing];
        }
      }
    });
  } else {
    // Clear out some things when no longer searching.
    _searchTextField.state = DEHiddenSearch;
  }

  [_root setNeedsLayout];
}

- (void)setSearchResultIndex:(NSUInteger)index andCount:(NSUInteger)count
{
  if (_searchResultIndex == index && _searchResultCount == count) {
    return;
  }

  _searchResultIndex = index;
  _searchResultCount = count;

  if (_searchResultCount) {
    _searchTextField.resultHintText =
      [NSString stringWithFormat:@"%lu of %lu", _searchResultIndex + 1, _searchResultCount];
  } else {
    _searchTextField.resultHintText = @"";
  }

  _prevButton.enabled = _searchResultCount != 0;
  _nextButton.enabled = _searchResultCount != 0;
}

- (void)setContainerLoopIndex:(NSUInteger)loopIndex loopCount:(NSUInteger)loopCount
{
  [_loopIndexFieldNode setLoopIndex:loopIndex loopCount:loopCount];
  _loopIndexFieldNode.enable = loopCount > 1;
}

- (void)updateSelectedLayerName:(NSString *)selectedLayerName shouldFocus:(BOOL)shouldFocus
{
  [_searchTextField updateSelectedLayerName:selectedLayerName shouldFocus:shouldFocus];
}

- (BOOL)isSearchBarEmpty
{
  return _searchTextField.categoryStringFilterIsEmpty && _searchTextField.stringValue.length == 0;
}

- (void)preselectLayerFilterWithLayerName:(NSString *)layerName
{
  [_filterCategories removeAllObjects];
  [_filterCategories addObject:@(DEPatchGraphSearchFilterCategoryLayer)];
  [_searchTextField clearAllCategoryStrings];
  _searchTextField.searchField.stringValue = @"";
  [_searchTextField addCategoryString:kPatchGraphSearchFilterCategoryLayerString
                   shouldAddLayerMenu:YES
                   preselectLayerName:layerName];
  for (NSMenuItem *item in [_searchMenu itemArray]) {
    if (item.tag == DEPatchGraphSearchFilterCategoryLayer) {
      item.state = NSControlStateValueOn;
    } else {
      item.state = NSControlStateValueOff;
    }
  }

  // Refresh search results
  [self.delegate navBarDidChangeQuery:nil filterCategories:[_filterCategories copy]];
}

- (void)restorePatchGraphSearchQuery:(DEPatchGraphSearchQuery *)searchQuery
{
  // If no filter has applied, just close the search bar.
  if (searchQuery.filterCategories.count == 0 && searchQuery.query.length == 0 && searchQuery.layerId == nil) {
    [self _collapseNavBar];
    return;
  }

  [self setIsSearching:YES hasFocus:searchQuery.isFocused];
  [_searchTextField setupViewForFocusState];

  [_filterCategories removeAllObjects];
  if (searchQuery.filterCategories.count != 0) {
    [_filterCategories addObjectsFromArray:searchQuery.filterCategories];
  }

  _searchTextField.searchField.stringValue = searchQuery.query ?: @"";
  [_searchTextField clearAllCategoryStrings];

  for (NSMenuItem *item in [_searchMenu itemArray]) {
    item.state = NSControlStateValueOff;
  }
  for (NSNumber *filterCategory in searchQuery.filterCategories) {
    const DEPatchGraphSearchFilterCategory category =
      static_cast<DEPatchGraphSearchFilterCategory>(filterCategory.unsignedIntValue);
    [_searchTextField addCategoryString:[self _getStringWithFilterCategory:category]
                     shouldAddLayerMenu:category == DEPatchGraphSearchFilterCategoryLayer
                     preselectLayerName:searchQuery.layerName];
    [_searchMenu itemWithTag:category].state = NSControlStateValueOn;
  }
}

- (void)_collapseNavBar
{
  [self _updateSearchFilterCategories:nil];
  [self.delegate navBarSearchShouldEnd];
  [self setIsSearching:NO hasFocus:NO];
}

#pragma mark - Search

- (void)patchInsertionButtonClicked:(DYPushButton *)sender
{
  [self.delegate navBarShouldBeginPatchInsertion];
}

- (void)searchButtonClicked:(DYPushButton *)sender
{
  [self.delegate navBarSearchShouldBegin];
  [[DEFalcoAnalytics sharedAnalytics] logEnteredPatchGraphSearchWithEntrypoint:DEPatchGraphSearchEntryPointMain];
}

- (void)doneButtonClicked:(DYPushButton *)sender
{
  [self _collapseNavBar];
  [[DEFalcoAnalytics sharedAnalytics] logExitedPatchGraphSearch];
}

- (void)searchNextButtonClicked:(DYPushButton *)sender
{
  [self.delegate navBarSearchShowNextResult];
  [[DEFalcoAnalytics sharedAnalytics] logCycledThroughPatchGraphSearchResult:_searchTextField.searchField.stringValue];
}

- (void)searchPreviousButtonClicked:(DYPushButton *)sender
{
  [self.delegate navBarSearchShowPreviousResult];
  [[DEFalcoAnalytics sharedAnalytics] logCycledThroughPatchGraphSearchResult:_searchTextField.searchField.stringValue];
}

#pragma mark - NSControlTextEditingDelegate

- (void)controlTextDidChange:(NSNotification *)obj
{
  [self.delegate navBarDidChangeQuery:_searchTextField.searchField.stringValue];
}

- (BOOL)control:(NSControl *)control textView:(NSTextView *)textView doCommandBySelector:(SEL)commandSelector
{
  if (commandSelector == @selector(insertNewline:)) {
    if (NSApp.currentEvent.shiftIsDown) {
      [self.delegate navBarSearchShowPreviousResult];
    } else {
      [self.delegate navBarSearchShowNextResult];
    }
    [[DEFalcoAnalytics sharedAnalytics]
      logCycledThroughPatchGraphSearchResult:_searchTextField.searchField.stringValue];
  } else if (commandSelector == @selector(cancelOperation:)) {
    [self.delegate navBarSearchShouldEnd];
    return YES;
  } else if (commandSelector == @selector(deleteBackward:)) {
    if (_searchTextField.searchField.stringValue.length >= 1 &&
        (textView.selectedRange.location || textView.selectedRange.length)) {
      // Don't handle delete if we have a non-empty query string.
      return NO;
    }

    if (_filterCategories.count) {
      const NSUInteger lastSelectedFilterCategoryIndex = _filterCategories.count - 1;
      const DEPatchGraphSearchFilterCategory filterCategory = static_cast<DEPatchGraphSearchFilterCategory>(
        _filterCategories[lastSelectedFilterCategoryIndex].unsignedIntValue);
      const NSInteger idx = [_searchMenu indexOfItemWithTag:filterCategory];
      NSMenuItem *const item = [_searchMenu itemAtIndex:idx];
      [self _updateSearchFilterCategories:item];
      return YES;
    }
  } else if (commandSelector == @selector(moveLeft:)) {
    if (textView.selectedRange.location == 0 && textView.selectedRange.length == 0) {
      [_searchTextField moveFocusToCategoryFilter];
    }
  }

  return NO;
}

#pragma mark - DYLoopIndexFieldNodeDelegate

- (void)loopIndexFieldNode:(DYLoopIndexFieldNode *)loopIndexFieldNode didChangeLoopIndex:(NSUInteger)loopIndex
{
  [self.delegate navBarDidChangeLoopIndex:loopIndex];
}

#pragma mark - Private

- (void)_updateComponentContext
{
  if (!_containerName.length) {
    _contextNode.enable = NO;
    _mainMessageNode.enable = NO;
    return;
  }

  _contextNode.enable = YES;
  _mainMessageNode.enable = YES;

  [_mainMessageView setAttributedString:[[NSAttributedString alloc]
                                          initWithString:[NSString stringWithFormat:@"Component: %@", _containerName]
                                              attributes:@{
                                                NSFontAttributeName : [NSFont fbePathBarFont],
                                                NSForegroundColorAttributeName :
                                                  deColorOr([NSColor labelColor], [NSColor fbePathBarTextColor]),
                                              }]];

  NSString *const contextName =
    _containerIsInstance ? NSLocalizedString(@"Instance", nil) : NSLocalizedString(@"Main", nil);
  [_contextNameView setAttributedString:[[NSAttributedString alloc]
                                          initWithString:[contextName localizedUppercaseString]
                                              attributes:@{
                                                NSFontAttributeName : [NSFont boldSystemFontOfSize:8.0],
                                                NSForegroundColorAttributeName :
                                                  deColorOr([DEColor textPurple], [NSColor fbePathBarTextColor]),
                                              }]];
}

- (NSMenu *)_createSearchMenu
{
  NSMenu *const menu = [NSMenu new];
  NSMenuItem *item;
  if (@available(macOS 14.0, *)) {
    [menu addItem:[NSMenuItem sectionHeaderWithTitle:NSLocalizedString(@"Filter by\u003A", nil)]];
  } else {
    item = [[NSMenuItem alloc] initWithTitle:NSLocalizedString(@"Filter by\u003A", nil) action:nil keyEquivalent:@""];
    [menu addItem:item];
  }

  item = [[NSMenuItem alloc] initWithTitle:NSLocalizedString(@"Layer", nil)
                                    action:@selector(_updateSearchFilterCategories:)
                             keyEquivalent:@""];
  item.target = self;
  item.tag = DEPatchGraphSearchFilterCategoryLayer;
  [menu addItem:item];
  [menu addItem:[NSMenuItem separatorItem]];

  if (@available(macOS 14.0, *)) {
    [menu addItem:[NSMenuItem sectionHeaderWithTitle:NSLocalizedString(@"Patch types\u003A", nil)]];
  } else {
    item = [[NSMenuItem alloc] initWithTitle:NSLocalizedString(@"Patch types\u003A", nil) action:nil keyEquivalent:@""];
    [menu addItem:item];
  }

  item = [[NSMenuItem alloc] initWithTitle:kPatchGraphSearchFilterCategoryInteractionsString
                                    action:@selector(_updateSearchFilterCategories:)
                             keyEquivalent:@""];
  item.target = self;
  item.tag = DEPatchGraphSearchFilterCategoryInteractions;
  [menu addItem:item];

  item = [[NSMenuItem alloc] initWithTitle:kPatchGraphSearchFilterCategoryLayerOutputsString
                                    action:@selector(_updateSearchFilterCategories:)
                             keyEquivalent:@""];
  item.target = self;
  item.tag = DEPatchGraphSearchFilterCategoryLayerOutputs;
  [menu addItem:item];

  item = [[NSMenuItem alloc] initWithTitle:kPatchGraphSearchFilterCategoryPropertiesString
                                    action:@selector(_updateSearchFilterCategories:)
                             keyEquivalent:@""];
  item.target = self;
  item.tag = DEPatchGraphSearchFilterCategoryProperties;
  [menu addItem:item];

  return menu;
}

- (void)_updateSearchFilterCategories:(nullable id)sender
{
  NSMenuItem *const menuItem = DESafeCastToClass(sender, NSMenuItem);
  const DEPatchGraphSearchFilterCategory filterCategory = static_cast<DEPatchGraphSearchFilterCategory>(menuItem.tag);

  if (filterCategory == DEPatchGraphSearchFilterCategoryNone) {
    for (NSMenuItem *item in [_searchMenu itemArray]) {
      item.state = NSControlStateValueOff;
    }
    [_searchTextField clearAllCategoryStrings];
    [_filterCategories removeAllObjects];
  } else {
    if (menuItem.state == NSControlStateValueOn) {
      menuItem.state = NSControlStateValueOff;
      const NSUInteger index = [_filterCategories indexOfObject:@(filterCategory)];
      if (index != NSNotFound) {
        [_filterCategories removeObjectAtIndex:index];
        [_searchTextField removeCategoryStringAtIndex:index];
      } else {
        DEReportMustFix(@"Index %lu is out of bounds", (unsigned long)index);
      }
    } else {
      const BOOL isLayerFilterCategory = filterCategory == DEPatchGraphSearchFilterCategoryLayer;
      NSString *const categoryString =
        isLayerFilterCategory ? kPatchGraphSearchFilterCategoryLayerString : menuItem.title;
      menuItem.state = NSControlStateValueOn;
      [_filterCategories addObject:@(filterCategory)];
      [_searchTextField addCategoryString:categoryString
                       shouldAddLayerMenu:isLayerFilterCategory
                       preselectLayerName:nil];
    }
  }

  [self.delegate navBarDidChangeFilterCategories:[_filterCategories copy]];
}

#pragma mark - DESearchFieldDelegate

- (void)setupViewForFocus
{
}

- (DEDropdownMenu)getLayerMenu
{
  return [self.delegate navBarSearchGetLayerMenu];
}

- (void)searchFieldHasFocus:(DESearchField *)searchField
{
  if (searchField.state == DEActiveSearch) {
    [self.delegate navBarSearchShouldBegin];
  }
}

- (void)cancelButtonClicked
{
  for (NSMenuItem *item in [_searchMenu itemArray]) {
    item.state = NSControlStateValueOff;
  }
  [_filterCategories removeAllObjects];
  [self.delegate navBarDidChangeQuery:nil filterCategories:[_filterCategories copy]];
}

- (void)deleteCategoryFilter:(NSString *)categoryFilter prependWithQueryString:(NSString *)queryString
{
  [self deleteCategoryFilter:categoryFilter];

  if (queryString.length != 0) {
    NSString *const newQueryString = [queryString stringByAppendingString:_searchTextField.stringValue];
    _searchTextField.searchField.stringValue = newQueryString;
    [self.delegate navBarDidChangeQuery:newQueryString];
  }
}

- (void)deleteCategoryFilter:(NSString *)categoryFilter
{
  const DEPatchGraphSearchFilterCategory filterCategory = [self _getFilterCategoryWithString:categoryFilter];
  const NSInteger idx = [_searchMenu indexOfItemWithTag:filterCategory];
  NSMenuItem *const item = [_searchMenu itemAtIndex:idx];
  [self _updateSearchFilterCategories:item];
}

- (DEPatchGraphSearchFilterCategory)_getFilterCategoryWithString:(NSString *)string
{
  if ([string isEqualToString:kPatchGraphSearchFilterCategoryLayerString]) {
    return DEPatchGraphSearchFilterCategoryLayer;
  } else if ([string isEqualToString:kPatchGraphSearchFilterCategoryInteractionsString]) {
    return DEPatchGraphSearchFilterCategoryInteractions;
  } else if ([string isEqualToString:kPatchGraphSearchFilterCategoryLayerOutputsString]) {
    return DEPatchGraphSearchFilterCategoryLayerOutputs;
  } else if ([string isEqualToString:kPatchGraphSearchFilterCategoryPropertiesString]) {
    return DEPatchGraphSearchFilterCategoryProperties;
  }

  return DEPatchGraphSearchFilterCategoryNone;
}

- (NSString *)_getStringWithFilterCategory:(DEPatchGraphSearchFilterCategory)filterCategory
{
  if (filterCategory == DEPatchGraphSearchFilterCategoryLayer) {
    return kPatchGraphSearchFilterCategoryLayerString;
  } else if (filterCategory == DEPatchGraphSearchFilterCategoryInteractions) {
    return kPatchGraphSearchFilterCategoryInteractionsString;
  } else if (filterCategory == DEPatchGraphSearchFilterCategoryLayerOutputs) {
    return kPatchGraphSearchFilterCategoryLayerOutputsString;
  } else if (filterCategory == DEPatchGraphSearchFilterCategoryProperties) {
    return kPatchGraphSearchFilterCategoryPropertiesString;
  }

  return @"";
}

@end

NS_ASSUME_NONNULL_END
