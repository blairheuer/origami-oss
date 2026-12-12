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

NS_ASSUME_NONNULL_BEGIN

@class DEJTabItem;

@protocol DEJTabViewDelegate <NSObject>

/// Called when a tab item is selected.
- (void)tabItemSelected:(DEJTabItem *)tabItem atIndex:(NSUInteger)index;

@end

/// A view that displays a horizontal tab bar with an NSTabView for switching content.
/// Uses SF Symbol-based DEJTabItem instances for the tab bar items.
@interface DEJTabView : NSView

- (instancetype)initWithFrame:(NSRect)frame tabItems:(NSArray<DEJTabItem *> *)items NS_DESIGNATED_INITIALIZER;
- (instancetype)initWithFrame:(NSRect)frameRect NS_UNAVAILABLE;
- (instancetype)initWithCoder:(NSCoder *)coder NS_UNAVAILABLE;

@property (nullable, nonatomic, weak) id<DEJTabViewDelegate> delegate;
@property (nonatomic, assign) NSUInteger indexSelected;
@property (nullable, nonatomic, copy) NSColor *tintColor;

@end

NS_ASSUME_NONNULL_END
