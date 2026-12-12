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

#import "NSSplitViewItem+CollapseObserver.h"

/**
 Internal class that will be returned instead of an NSSplitViewItem
 */
@interface _DECollapseObservedSplitViewItem : NSSplitViewItem
@property (nonatomic, weak) id<NSSplitViewItemCollapsedDelegate> collapsedDelegate;
@end

@implementation _DECollapseObservedSplitViewItem
- (void)setCollapsed:(BOOL)collapsed
{
  const BOOL currentValue = self.collapsed;
  if (currentValue != collapsed) {
    [super setCollapsed:collapsed];
    if (_collapsedDelegate) {
      [_collapsedDelegate splitViewItem:self didChangeCollapsedState:collapsed];
    }
  }
}

@end

@implementation NSSplitViewItem (CollapseObserver)

+ (__kindof NSSplitViewItem *const)newWithViewController:(NSViewController *)controller
                            collapseStateChangedDelegate:(id<NSSplitViewItemCollapsedDelegate>)collapsedDelegate
{
  _DECollapseObservedSplitViewItem *const item =
    [_DECollapseObservedSplitViewItem splitViewItemWithViewController:controller];
  if (!item) {
    return nil;
  }
  item.collapsedDelegate = collapsedDelegate;
  return item;
}

@end
