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

extern const CGFloat kDESplitViewItemUnconstrained;

@protocol DESplitViewItemObserver;

@interface DESplitViewItem : NSSplitViewItem

D_INIT_AND_NEW_UNAVAILABLE

@property (nonatomic, readonly, copy) NSString *identifier;

// If specified this will be the minimum size (in points) of this item
// Default kDESplitViewItemUnconstrained
@property (nonatomic, assign) CGFloat minimumSize;

// If specified this will be the maximum size (in points) of this item
// Default kDESplitViewItemUnconstrained
@property (nonatomic, assign) CGFloat maximumSize;

// If specified this will be the size we try to set this view to when we load the splitview
@property (nonatomic, assign) CGFloat preferredInitialSize;

// The initial size for this view based on other properties.
@property (nonatomic, readonly, assign) CGFloat computedInitialSize;

// Whether this item should resize alongside a window resize or try to be 'fixed'
// Default NO
@property (nonatomic, assign) BOOL isFixedPanel;

- (instancetype)initWithViewController:(NSViewController *)viewController identifier:(NSString *)identifier;

- (void)invalidate;

- (void)addObserver:(id<DESplitViewItemObserver>)observer;

- (void)removeObserver:(id<DESplitViewItemObserver>)observer;

@end

@protocol DESplitViewItemObserver <NSObject>
- (void)splitViewItem:(DESplitViewItem *)item collapsedChanged:(BOOL)collapsed;
@end
