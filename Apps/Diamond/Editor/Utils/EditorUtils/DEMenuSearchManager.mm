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

#import "DEMenuSearchManager.h"

#import <DEView/DEView.h>
#import <Utils/NSArray+DAdditions.h>
#import <Utils/NSString+DSearch.h>
#import <Utils/NSTimer+DEWeakTarget.h>

#pragma mark - Utility Classes

@interface DEMenuSearchManagerDelegateProxy : NSProxy <NSMenuDelegate>
@property (nonatomic, weak) NSObject<NSMenuDelegate> *existingDelegate;
@property (nonatomic, weak) NSObject<NSMenuDelegate> *additionalDelegate;
@end

@implementation DEMenuSearchManagerDelegateProxy
- (BOOL)_implementsSelector:(SEL)selector
{
  return selector == @selector(respondsToSelector:) || selector == @selector(menuDidClose:) ||
    selector == @selector(menuWillOpen:);
}

- (void)forwardInvocation:(NSInvocation *)invocation
{
  invocation.target = [self _implementsSelector:invocation.selector] ? (id)self : self.existingDelegate;
  [invocation invoke];
}

- (nullable NSMethodSignature *)methodSignatureForSelector:(SEL)sel
{
  if ([self _implementsSelector:sel]) {
    return [super methodSignatureForSelector:sel];
  }
  return [self.existingDelegate methodSignatureForSelector:sel];
}

- (BOOL)respondsToSelector:(SEL)aSelector
{
  if ([self _implementsSelector:aSelector]) {
    return YES;
  }
  return [_existingDelegate respondsToSelector:aSelector];
}

- (void)menuDidClose:(NSMenu *)menu
{
  if ([self.additionalDelegate respondsToSelector:@selector(menuDidClose:)]) {
    [self.additionalDelegate menuDidClose:menu];
  }
  if ([self.existingDelegate respondsToSelector:@selector(menuDidClose:)]) {
    [self.existingDelegate menuDidClose:menu];
  }
}

- (void)menuWillOpen:(NSMenu *)menu
{
  if ([self.additionalDelegate respondsToSelector:@selector(menuWillOpen:)]) {
    [self.additionalDelegate menuWillOpen:menu];
  }
  if ([self.existingDelegate respondsToSelector:@selector(menuWillOpen:)]) {
    [self.existingDelegate menuWillOpen:menu];
  }
}

@end

// This is the height of the actual search bar
static const CGFloat kDESearchBarHeight = 30;
// The text field will be inset by this amount on each side horizontally
static const CGFloat kDESearchBarHorizontalPadding = 6;
// The size of the containing view will be this + kDESearchBarHeight (We don't add padding on top)
static const CGFloat kDESearchBarVerticalPadding = 6;
/**
 We don't use NSSearchField because it causes a crash when becoming first responder.
 There's some articles and workarounds for it but NSTextField works better so
 using a custom view here is a better option
 */
@interface DEMenuSearchFieldView : DEView
@property (nonatomic, readonly, strong) NSTextField *searchField;
@end

@implementation DEMenuSearchFieldView
- (instancetype)initWithFrame:(NSRect)frameRect
{
  self = [super initWithFrame:frameRect];
  if (!self) {
    return nil;
  }
  _searchField = [[NSTextField alloc] initWithFrame:self.bounds];
  _searchField.bezeled = YES;
  _searchField.bezelStyle = NSTextFieldRoundedBezel;
  [self addSubview:_searchField];
  return self;
}

- (void)setPlaceholder:(NSString *)placeholder
{
  _searchField.placeholderString = placeholder;
}

- (void)layout
{
  [super layout];
  // Since we don't reload this item (to keep first responder working)
  // we use the window width. This is the true width of the menu
  const CGFloat width = self.window.frame.size.width;
  self.frame = {.size = {width, DEMenuSearchFieldView.defaultSize.height}};
  _searchField.frame = {{kDESearchBarHorizontalPadding, 0},
                        {width - (kDESearchBarHorizontalPadding * 2), kDESearchBarHeight}};
}

+ (CGSize)defaultSize
{
  return {200, kDESearchBarHeight + kDESearchBarVerticalPadding};
}

@end

#pragma mark - DEMenuSearchManager

@interface DEMenuSearchManager () <NSSearchFieldDelegate, NSMenuDelegate>
@end

@implementation DEMenuSearchManager {
  NSTimer *_debounceTimer;
  DEMenuSearchFieldView *_searchFieldView;
  NSMenuItem *_searchFieldItem;
  // Used as the base for filtering
  NSMenu *_menu;
  NSArray<NSMenuItem *> *_originalItemArray;
  DEMenuSearchManagerDelegateProxy *_menuProxy;
  id<DEMenuSearchHandler> _searchHandler;
}

- (instancetype)initWithMenu:(NSMenu *)menu
                 placeholder:(NSString *)placeholder
               searchHandler:(id<DEMenuSearchHandler>)searchHandler
{
  self = [super init];
  if (!self) {
    return nil;
  }
  _menu = menu;
  _searchHandler = searchHandler;
  // This doesn't inherit from NSObject so there's no initializer
  _menuProxy = [DEMenuSearchManagerDelegateProxy alloc];
  _menuProxy.additionalDelegate = self;
  _menuProxy.existingDelegate = _menu.delegate;
  _menu.delegate = _menuProxy;
  // We want to be a delegate of menu so we know when it's closed
  // however, we don't want to mess with any other delegates so we proxy delegate
  _searchFieldItem = [NSMenuItem new];
  _searchFieldView = [[DEMenuSearchFieldView alloc] initWithFrame:{.size = DEMenuSearchFieldView.defaultSize}];
  _searchFieldView.searchField.delegate = self;
  [_searchFieldView setPlaceholder:placeholder];
  _searchFieldItem.view = _searchFieldView;
  _originalItemArray = _menu.itemArray;
  return self;
}

#pragma mark - NSSearchFieldDelegate

- (void)controlTextDidChange:(NSNotification *)obj
{
  if (obj.object == _searchFieldView.searchField) {
    NSString *const search = _searchFieldView.searchField.stringValue;
    if (_debounceTimer.isValid) {
      [_debounceTimer invalidate];
    }
    auto __weak weakSelf = self;
    _debounceTimer = [[NSTimer alloc] initWithFireDate:[NSDate dateWithTimeIntervalSinceNow:0.3]
                                              interval:0
                                               repeats:NO
                                                 block:^(NSTimer *_Nonnull timer) {
                                                   [weakSelf updateSearch:search];
                                                 }];
    [NSRunLoop.mainRunLoop addTimer:_debounceTimer forMode:NSEventTrackingRunLoopMode];
  }
}

- (void)updateSearch:(NSString *)currentSearch
{
  // Filter based on search results
  const BOOL hasSearch =
    [currentSearch stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet].length > 0;
  // Perform filtering if needed
  NSArray<NSMenuItem *> *const filtered =
    hasSearch ? [_searchHandler filterItems:_originalItemArray withSearch:currentSearch] : _originalItemArray;
  // Apply filtering. We don't set itemArray here directly as it will
  // cause our text field to remount and messes with firstResponder
  NSArray<NSMenuItem *> *const existingItems = _menu.itemArray;
  for (NSMenuItem *existing in existingItems) {
    if (existing == _searchFieldItem) {
      continue;
    }
    [_menu removeItem:existing];
  }
  for (NSMenuItem *newItem in filtered) {
    if (newItem == _searchFieldItem) {
      continue;
    }
    [_menu addItem:newItem];
  }
  // If we got no results, put an empty state item
  if (filtered.count == 0 && hasSearch) {
    NSMenuItem *const noResults = [[NSMenuItem alloc]
      initWithTitle:NSLocalizedString(@"No Results",
                                      @"The string to show when searching a menu and there are no results")
             action:nil
      keyEquivalent:@""];
    noResults.image = [NSImage imageWithSystemSymbolName:@"text.magnifyingglass"
                                accessibilityDescription:@"Magnifying glass icon for empty result"];
    noResults.enabled = NO;
    [_menu addItem:noResults];
  }
  [_searchFieldView setNeedsLayout];
}

#pragma mark - NSMenuDelegate

- (void)menuWillOpen:(NSMenu *)menu
{
  // Make sure we have the latest snapshot of the menu items
  _originalItemArray = [@[ _searchFieldItem ] arrayByAddingObjectsFromArray:menu.itemArray];
  _searchFieldView.searchField.stringValue = @"";
  [self updateSearch:@""];
  // Inject our search field at the top
  [menu insertItem:_searchFieldItem atIndex:0];
  dispatch_async(dispatch_get_main_queue(), ^{
    [self->_searchFieldView setNeedsLayout];
  });
}

- (void)menuDidClose:(NSMenu *)menu
{
  // Remove our search field from the menu
  menu.itemArray = [menu.itemArray filter:^BOOL(NSMenuItem *_Nonnull obj) {
    return obj != _searchFieldItem;
  }];
  NSMutableArray<NSMenuItem *> *const mutableItems = _originalItemArray.mutableCopy;
  [mutableItems removeObject:_searchFieldItem];
  _originalItemArray = mutableItems;
  menu.itemArray = _originalItemArray;
}

@end
