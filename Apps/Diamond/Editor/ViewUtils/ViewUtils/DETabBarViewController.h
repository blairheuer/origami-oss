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

#import <Cocoa/Cocoa.h>
#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

/**
 View controllers can conform to this protocol and use -attributedTitle vs NSViewController's
 -title method to provide attributed tab labels. This allows things like SF Symbols or icons to be shown.
 Style won't apply if useSegmentedControl is set to YES
 */

typedef NS_ENUM(NSUInteger, DETabBarStyle) {
  /* Default style, content is positioned below tabs */
  DETabBarStyleContentBelowTabs,

  /* Tabs are rendered over content with a translucent effect */
  DETabBarStyleContentTranslucency,
};

@protocol DETabBarViewControllerDelegate;

/**
 macOS 10.12+ has window tabs, but they come with some behavior like the + button that is hard
 to customize, so this is a custom implementation that allows you to easily add child view controllers as tabs.
 */
@interface DETabBarViewController : NSViewController

D_INIT_AND_NEW_UNAVAILABLE

@property (nonatomic, readonly, assign) NSUInteger selectedTabIndex;
@property (nonatomic, readonly, assign) NSUInteger numberOfTabs;
// Renders with a Tahoe style segmented control
@property (nonatomic, assign) BOOL useSegmentedControl;
// Only applies if useSegmentedControl is NO
@property (nonatomic, strong) NSColor *tabBackgroundColor;

// Set this to YES for tab controllers that may overlap floating content
@property (nonatomic, assign) BOOL automaticallyAdjustSafeAreaInsets;

/**
 This can be read by child view controllers when the style is set to DETabBarStyleContentTranslucency
 so that the content can be inset correctly
 */
@property (nonatomic, readonly, assign) NSUInteger tabBarTopInset;

/**
 This can be used to get the current view controller for the selected tab, or nil if there are no tabs
 */
@property (nullable, nonatomic, strong) NSViewController *currentTabViewController;

/**
 The tab content will be automatically shown when the tab is changed, so the delegate isn't required, but one can be specified
 to get additional state callbacks from the tab view controller
 */
- (instancetype)initWithDelegate:(nullable id<DETabBarViewControllerDelegate>)delegate
                           style:(DETabBarStyle)style NS_DESIGNATED_INITIALIZER;
D_INIT_WITH_CODER_AND_NIB_NAME_UNAVAILABLE

/**
 Use this to programatically change the selected tab
 */
- (void)selectTabAtIndex:(NSUInteger)index;

/**
 Adds a new tab to the end of the current tabs. The title of the tab will be the .title property of the view controller
 */
- (void)addTabViewController:(NSViewController *)viewController;

/**
 If viewController is managed by this tab controller then it will be removed. If not this will no-op
 */
- (void)removeTabViewController:(NSViewController *)viewController;

/**
 Enumerates all the tab controllers and removes the first one passing YES for the test block (or none, if none of them pass)
 */
- (void)removeFirstTabViewControllerPassingTest:(BOOL (^)(__kindof NSViewController *const viewController))test;

/// Call this to do dynamic titles
- (void)invalidateTitles;

/// Can be used to be notified when the tab is switched to. Will only be called once
- (void)notifyWhenTabWithIndex:(NSUInteger)index isSelected:(void (^)())callback;

@end

@protocol DETabBarViewControllerDelegate <NSObject>

- (void)tabViewController:(DETabBarViewController *)viewController didSelectTabAtIndex:(NSUInteger)index;

- (void)tabViewController:(DETabBarViewController *)viewController
  didAddTabWithViewController:(__kindof NSViewController *)controller;

- (void)tabViewController:(DETabBarViewController *)viewController
  didRemoveTabWithViewController:(__kindof NSViewController *)controller;

@end

@interface NSViewController (DETabBarViewController)

// This can be used to get the parent tab view controller from a child view controller that's contained as a tab
@property (nullable, nonatomic, readonly) DETabBarViewController *tabBarViewController;

@end

@protocol DETabBarSurfaceUsesAttributedTitle <NSObject>
- (NSAttributedString *)attributedTitleForSelected:(BOOL)selected;
@end

NS_ASSUME_NONNULL_END
