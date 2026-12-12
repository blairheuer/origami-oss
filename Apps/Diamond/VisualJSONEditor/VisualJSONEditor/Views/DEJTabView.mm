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

#import "DEJTabView.h"

#import "DEJTabItem.h"

static const CGFloat kDEJTabBarHeight = 24.0;

@implementation DEJTabView {
  NSArray<DEJTabItem *> *_tabItems;
  NSView *_tabBarContainer;
  NSTabView *_tabView;
}

- (instancetype)initWithFrame:(NSRect)frame tabItems:(NSArray<DEJTabItem *> *)items
{
  self = [super initWithFrame:frame];
  if (!self) {
    return nil;
  }

  NSAssert(items.count > 0, @"Tab items cannot be empty");

  _tabItems = [items copy];
  _tintColor = [NSColor controlAccentColor];

  // Tab bar container at the top
  _tabBarContainer =
    [[NSView alloc] initWithFrame:NSMakeRect(0, NSHeight(frame) - kDEJTabBarHeight, NSWidth(frame), kDEJTabBarHeight)];
  _tabBarContainer.autoresizingMask = NSViewWidthSizable | NSViewMinYMargin;
  [self addSubview:_tabBarContainer];

  // Tab view (no tabs visible — we manage the tab bar ourselves)
  _tabView = [[NSTabView alloc] initWithFrame:NSMakeRect(0, 0, NSWidth(frame), NSHeight(frame) - kDEJTabBarHeight)];
  _tabView.tabViewType = NSNoTabsNoBorder;
  _tabView.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;
  [self addSubview:_tabView];

  // Add tab items to the tab bar and tab view
  CGFloat tabItemWidth = NSWidth(frame) / (CGFloat)items.count;
  for (NSUInteger i = 0; i < items.count; i++) {
    DEJTabItem *item = items[i];
    item.tintColor = _tintColor;
    [item setTarget:self action:@selector(_tabSelected:)];
    item.frame = NSMakeRect(tabItemWidth * i, 0, tabItemWidth, kDEJTabBarHeight);
    item.autoresizingMask = NSViewWidthSizable;
    [_tabBarContainer addSubview:item];

    NSTabViewItem *tabViewItem = [[NSTabViewItem alloc] initWithIdentifier:nil];
    item.contentView.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;
    tabViewItem.view = item.contentView;
    tabViewItem.initialFirstResponder = item.contentView;
    [_tabView addTabViewItem:tabViewItem];
  }

  // Select the first tab by default
  items.firstObject.selected = YES;
  _indexSelected = 0;

  return self;
}

- (void)layout
{
  [super layout];

  // Re-layout tab items equally across the tab bar
  CGFloat tabItemWidth = NSWidth(_tabBarContainer.bounds) / (CGFloat)_tabItems.count;
  for (NSUInteger i = 0; i < _tabItems.count; i++) {
    _tabItems[i].frame = NSMakeRect(tabItemWidth * i, 0, tabItemWidth, kDEJTabBarHeight);
  }
}

#pragma mark - Tab Selection

- (void)_tabSelected:(DEJTabItem *)sender
{
  NSUInteger index = [_tabItems indexOfObject:sender];
  if (index != NSNotFound) {
    [self _selectTabAtIndex:index];
    [_delegate tabItemSelected:sender atIndex:index];
  }
}

- (void)_selectTabAtIndex:(NSUInteger)index
{
  for (DEJTabItem *item in _tabItems) {
    item.selected = NO;
  }
  _tabItems[index].selected = YES;
  [_tabView selectTabViewItemAtIndex:index];
  _indexSelected = index;
}

#pragma mark - Properties

- (void)setIndexSelected:(NSUInteger)indexSelected
{
  if (_indexSelected == indexSelected) {
    return;
  }
  if (indexSelected >= _tabItems.count) {
    return;
  }
  [self _selectTabAtIndex:indexSelected];
}

- (void)setTintColor:(nullable NSColor *)tintColor
{
  if ([_tintColor isEqual:tintColor]) {
    return;
  }
  _tintColor = [tintColor copy];
  for (DEJTabItem *item in _tabItems) {
    item.tintColor = tintColor;
  }
}

@end
