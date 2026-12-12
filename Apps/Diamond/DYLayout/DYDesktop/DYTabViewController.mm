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

#import "DYTabViewController.h"

#import <DYDesktop/DYTabViewChildController+Internal.h>
#import <DYLayout/DYLayout.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DYTabViewController

- (void)addTabViewItem:(DYTabViewItem *)tabViewItem
{
  DYTabViewChildController *vc = tabViewItem.viewController;
  vc.tabSize = self.tabSize;
  NSTabViewItem *const item = [NSTabViewItem tabViewItemWithViewController:vc];
  item.image = tabViewItem.image;
  [super addTabViewItem:item];
}

- (void)viewWillAppear
{
  [self _syncToTabViewItem:self.tabViewItems[self.selectedTabViewItemIndex]];
}

- (void)_syncToTabViewItem:(nullable NSTabViewItem *)tabViewItem
{
  // If this is the contentViewController for the window, then sync the title.
  if (NSWindow *const window = self.view.window; window.contentViewController == self) {
    if (NSString *const title = tabViewItem.viewController.title) {
      window.title = title;
    }
  }
}

#pragma mark - NSTabViewDelegate

- (void)tabView:(NSTabView *)tabView didSelectTabViewItem:(nullable NSTabViewItem *)tabViewItem
{
  [super tabView:tabView didSelectTabViewItem:tabViewItem];
  [self _syncToTabViewItem:tabViewItem];
}

@end

NS_ASSUME_NONNULL_END
