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

#import "DEColorTabView.h"

#import <DEReportObjC/DEReportObjC.h>
#import <DYLayout/DYLayout.h>
#import <DesktopUIUtils/NSImage+Color.h>
#import <Inspector/DEUnmanagedColorPicker.h>
#import <OrigamiStyles/NSColor+DEColors.h>
#import <Utils/DSetterDefines.h>

#import "DEColorTabItem.h"

static const CGFloat kDEColorTabBarPadding = 8.0;
static const CGFloat kDEColorTabBarHeight = 36.0;

NS_ASSUME_NONNULL_BEGIN

@implementation DEColorTabView {
  DYContainer *_root;
  NSArray<DEColorTabItem *> *_tabItems;
  NSTabView *_tabView;
}

- (instancetype)initWithFrame:(NSRect)frame tabItems:(NSArray<DEColorTabItem *> *)items
{
  self = [super initWithFrame:{frame.origin, {frame.size.width, frame.size.height + kDEColorTabBarHeight}}];
  if (!self) {
    return nil;
  }

  DEReportMustFixIf(items.count == 0, @"Items cannot be an empty array");

  self.backgroundColor = [NSColor deColorPickerBgColor];

  DYView *containerView = [DYView new];
  _root = [DYContainer newWithView:containerView];
  _root.direction = DYContainerDirectionVertical;
  _root.alignment = DYAlignmentCenter;

  DYContainer *tabBar = [DYContainer newWithView:[DYView new]];
  tabBar.direction = DYContainerDirectionHorizontal;
  tabBar.alignment = DYAlignmentCenter;
  tabBar.size = [DYSize W:DYDimension.Grow H:[DYDimension Fixed:kDEColorTabBarHeight]];
  tabBar.paddings = [DYEdgeInsets Top:kDEColorTabBarPadding];

  [_root addChild:tabBar];

  _tabView = [NSTabView new];
  _tabView.tabViewType = NSNoTabsNoBorder;

  DYNode *tabViewNode = [DYNode newWithView:(id<DYViewProtocol>)_tabView];
  tabViewNode.size = [DYSize Same:DYDimension.Grow];
  [_root addChild:tabViewNode];

  _tintColor = [NSColor fbeAccentColor];
  _tabItems = [items copy];

  for (DEColorTabItem *item in _tabItems) {
    item.tintColor = _tintColor;
    [item setTarget:self action:@selector(tabSelected:)];
    DYNode *itemNode = [DYNode newWithView:item];
    itemNode.size = [DYSize Same:DYDimension.Grow];
    [tabBar addChild:itemNode];

    NSTabViewItem *tabItem = [[NSTabViewItem alloc] initWithIdentifier:nil];
    item.mainView.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;

    const NSSize mainViewSize = item.mainView.frame.size;
    item.preferredSize = {mainViewSize.width, mainViewSize.height + kDEColorTabBarHeight};

    tabItem.view = item.mainView;
    tabItem.initialFirstResponder = item.mainView;
    [_tabView addTabViewItem:tabItem];
  }

  items.firstObject.selected = YES;

  [self addSubview:containerView];

  _root.size = [DYSize fromCGSize:self.frame.size];
  [_root setNeedsLayout];

  return self;
}

- (void)setFrame:(NSRect)frame
{
  [super setFrame:frame];
  _root.size = [DYSize fromCGSize:frame.size];
  [_root setNeedsLayout];
}

- (DEColorTabItem *)_updateUIAndReturnItemFromSelectedIndex:(NSUInteger)index
{
  DEColorTabItem *selectedItem = _tabItems[index];
  for (DEColorTabItem *item in _tabItems) {
    if (item == selectedItem) {
      item.selected = YES;
    } else {
      item.selected = NO;
    }
  }
  [_tabView selectTabViewItemAtIndex:index];
  return selectedItem;
}

- (void)tabSelected:(id)sender
{
  NSUInteger index = [_tabItems indexOfObject:sender];
  if (index != NSNotFound) {
    DEColorTabItem *selectedItem = [self _updateUIAndReturnItemFromSelectedIndex:index];
    [_delegate tabItemSelected:selectedItem atIndex:index];
  } else {
    DEReportMustFix(@"tabSelected could not found item with sender %@", sender);
  }
}

#pragma mark - Setters & Getters

- (void)setIndexSelected:(NSUInteger)indexSelected
{
  DSetterReturnIfSameValue(_indexSelected, indexSelected);

  if (indexSelected >= _tabItems.count) {
    DEReportMustFix(@"index out of bounds %ld", indexSelected);
    return;
  }

  _indexSelected = indexSelected;
  [self _updateUIAndReturnItemFromSelectedIndex:indexSelected];
}

- (void)setTintColor:(nullable NSColor *)tintColor
{
  DSetterReturnIfEqualObjects(_tintColor, tintColor);
  _tintColor = tintColor;
  [_tabItems makeObjectsPerformSelector:@selector(setTintColor:) withObject:tintColor];
}

@end

NS_ASSUME_NONNULL_END
