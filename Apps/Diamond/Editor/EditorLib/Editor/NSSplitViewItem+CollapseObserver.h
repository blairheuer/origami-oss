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

#import <AppKit/NSSplitViewItem.h>

NS_ASSUME_NONNULL_BEGIN

@protocol NSSplitViewItemCollapsedDelegate <NSObject>
- (void)splitViewItem:(NSSplitViewItem *)item didChangeCollapsedState:(BOOL)isCollapsed;
@end

/**
 TODO: Cleanup DESplitViewController
 We currently have DESplitViewItem which is designed to work with DESplitViewController, but it inherits from NSSplitViewItem.
 However, passing a DESplitViewItem into NSSplitViewController vs NSSplitViewItem yields different results, and i'm not sure why.
 The main advantage of DESplitViewItem is to notify when the item has been dragged collapsed so this is a much more lightweight subclass and my *hope* is that we can simply go back to NSSplitViewController and avoid having to have our own subclass
 but we'll still need to know when items are collapsed.
 */

@interface NSSplitViewItem (CollapseObserver)

/**
 Use this initializer to get an NSSplitViewItem that will notify the delegate whenever the collapsed state changes
 */
+ (__kindof NSSplitViewItem *const)newWithViewController:(NSViewController *)controller
                            collapseStateChangedDelegate:(id<NSSplitViewItemCollapsedDelegate>)collapsedDelegate;
@end

NS_ASSUME_NONNULL_END
