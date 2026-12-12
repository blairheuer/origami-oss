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

#import "DEWelcomeWindowTabView.h"

#import <DEReportObjC/DEReportObjC.h>
#import <DYDesktop/DYContainerView+Subclass.h>
#import <DesktopUIUtils/NSImage+Color.h>
#import <EditorLib/DEWelcomeWindowTabItemVC.h>
#import <Model/DEWelcomeWindowSection.h>
#import <OrigamiStyles/NSColor+DEColors.h>
#import <Utils/DSetterDefines.h>
#import <Utils/NSArray+DAdditions.h>

#import "DEWelcomeWindowSidebarItem.h"
#import "DEWelcomeWindowSidebarSectionItem.h"

NS_ASSUME_NONNULL_BEGIN

@implementation DEWelcomeWindowTabView {
  NSArray<DEWelcomeWindowTabItemVC *> *_tabItems;

  NSString *_title;
  NSTabView *_tabView;
}

- (instancetype)initWithTitle:(NSString *)title tabItems:(NSArray<DEWelcomeWindowTabItemVC *> *)items
{
  self = [super initWithFrame:NSZeroRect];
  if (!self) {
    return nil;
  }

  DEReportMustFixIf(items.count == 0, @"Items cannot be an empty array");

  _title = [title copy];
  self.backgroundColor = [NSColor deWashLightest];

  _tabView = [NSTabView new];
  _tabView.tabViewType = NSNoTabsNoBorder;
  DYNode *tabNode = [DYNode newWithView:(id<DYViewProtocol>)_tabView];
  tabNode.size = [DYSize Same:DYDimension.Grow];

  [self.root addChild:tabNode];

  _tabItems = [items copy];

  for (DEWelcomeWindowTabItemVC *item in _tabItems) {
    NSTabViewItem *tabItem = [[NSTabViewItem alloc] initWithIdentifier:nil];
    tabItem.view = item.view;
    [_tabView addTabViewItem:tabItem];
  }

  return self;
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
  [_tabView selectTabViewItemAtIndex:indexSelected];
}

- (DEWelcomeWindowSidebarSectionItem *)welcomeWindowSection
{
  const auto items =
    [_tabItems mapObjects:^id(DEWelcomeWindowTabItemVC *object, NSUInteger index, __unused BOOL *stop) {
      return [DEWelcomeWindowSidebarItem tabWithIcon:object.icon
                                               title:object.title
                                               index:index
                                             current:index == self->_indexSelected];
    }];

  return [[DEWelcomeWindowSidebarSectionItem alloc] initWithTitle:_title
                                                      buttonTitle:nil
                                                            items:items
                                                          section:DEWelcomeWindowSectionGettingStarted];
}

@end

NS_ASSUME_NONNULL_END
