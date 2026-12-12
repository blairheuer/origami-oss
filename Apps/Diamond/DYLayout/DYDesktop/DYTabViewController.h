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

#import <AppKit/AppKit.h>
#import <DYDesktop/DYTabViewItem.h>

NS_ASSUME_NONNULL_BEGIN

/// A tab view controller that makes it easy to use DYLayout to size each tab.
/// When used as the view controller of a window, it will sync the title of the active tab to the window.
@interface DYTabViewController : NSTabViewController

/// Specify the parent size of tabs to use for any tabs with layout. This will be the root
/// of layout, so you should only use Fixed and Auto dimensions.
@property (nonatomic, strong) DYSize *tabSize;

/// Expects a DYTabViewItem instead of an NSTabViewItem to define tabs.
- (void)addTabViewItem:(DYTabViewItem *)tabViewItem;

@end

NS_ASSUME_NONNULL_END
