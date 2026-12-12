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

#import <Foundation/Foundation.h>

#import <EditorLib/DESplitViewItem.h>
#import <Model/DEIdentifier.h>
#import <Utils/DDefines.h>

@protocol DESplitViewControllerDivideObserver;

typedef NS_ENUM(NSUInteger, DESplitViewControllerDirection) {
  DESplitViewControllerDirectionHorizontal = 0,
  DESplitViewControllerDirectionVertical = 1,
};

/// Returns the size for the dimension.
CGFloat DESplitViewDimension(const DESplitViewControllerDirection direction, const CGRect &bounds);

NS_ASSUME_NONNULL_BEGIN

// Allows us to use this with our custom DESplitView
// We don't subclass NSSplitViewController because it forces autolayout on our window
// Doesn't support ALL the features but is enough for what we need
@interface DESplitViewController : NSViewController

D_INIT_AND_NEW_UNAVAILABLE

D_INIT_WITH_CODER_UNAVAILABLE

- (instancetype)initWithNibName:(nullable NSNibName)nibNameOrNil
                         bundle:(nullable NSBundle *)nibBundleOrNil D_NOT_DESIGNATED_INITIALIZER;

// This requires at least 2 items right now and works best with only 2 items
- (instancetype)initWithItems:(NSArray<DESplitViewItem *> *)items
                    direction:(DESplitViewControllerDirection)direction NS_DESIGNATED_INITIALIZER;

// Observing information about the split view
- (void)addDivideObserver:(id<DESplitViewControllerDivideObserver>)observer forDividerAtIndex:(NSUInteger)index;
- (void)removeDivideObserver:(id<DESplitViewControllerDivideObserver>)observer;

// Split view items
- (nullable DESplitViewItem *)itemWithIdentifier:(NSString *)identifier;

// These can be used to hide/show other panels in the split
- (void)maximizeItemWithIdentifier:(NSString *)identifier;
- (void)restoreMaximizedItem;
- (BOOL)itemWithIdentifierMaximized:(NSString *)identifier;

// Split Info
- (CGFloat)positionOfDividerAtIndex:(NSUInteger)index;

- (void)setPosition:(CGFloat)position ofDividerAtIndex:(NSUInteger)index;

- (void)invalidate;

@property (nonatomic, assign) DESplitViewControllerDirection direction;

// Because we use full size content the splitview drag handle is actually behind the title/toolbar
// Setting this to YES adjust the tracking rect to allow you to uncollapse views from right under the toolbar
@property (nonatomic, assign) BOOL extendCollapseSupportToAccountForWindowTitlebar;

/// Allows overriding the divider color for this split view.
@property (nonatomic, readwrite, copy) NSColor *dividerColorOverride;

@end

NS_ASSUME_NONNULL_END

@protocol DESplitViewControllerDivideObserver <NSObject>

- (void)splitViewController:(DESplitViewController *)controller
             dividerAtIndex:(NSUInteger)index
            updatedPosition:(CGFloat)position;

@end
