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

#import <OrigamiUICore/DEUIWithSizeConstraints.h>
#import <Utils/DDefines.h>
#import <ViewUtils/DEControl.h>

NS_ASSUME_NONNULL_BEGIN

D_FINAL_CLASS
@interface DEInspectorSegmentedControl : DEControl <DEUIWithSizeConstraints>

D_INIT_AND_NEW_UNAVAILABLE
D_INIT_WITH_CODER_UNAVAILABLE

- (instancetype)initWithFrame:(CGRect)frame NS_DESIGNATED_INITIALIZER;

- (void)addItemWithTitle:(NSString *)itemTitle;
- (void)addItemsWithTitles:(NSArray<NSString *> *)itemTitles;
- (void)replaceItemsWithTitles:(NSArray<NSString *> *)itemTitles;
- (void)insertItemWithTitle:(NSString *)title atIndex:(NSInteger)index;
- (void)addItemWithImageName:(NSString *)imageName andTooltip:(NSString *)tooltip;
- (void)addItemsWithImageNames:(NSArray<NSString *> *)imageNames andTooltips:(NSArray<NSString *> *)tooltips;
- (void)replaceItemsWithImageNames:(NSArray<NSString *> *)imageNames andTooltips:(NSArray<NSString *> *)tooltips;
- (void)insertItemWithImageName:(NSString *)imageName andTooltip:(NSString *)tooltip atIndex:(NSInteger)index;
- (void)selectItemAtIndex:(NSInteger)index;

@property (atomic, readonly, assign) NSInteger selectedIndex;

// If this is set then the control will show "Multiple"
@property (nonatomic, assign) BOOL mixed;
@property (nonatomic, assign) BOOL unsupportedSelection;
@property (nonatomic, assign) BOOL isDelegated;

/**
 Ugly, but forwarding -nextKeyView, -previousKeyView to the underlying NSPopupButton causes an overrelease deep in
 AppKit when views are removed from superview.

 So... we need to leak the implementation detail and cry a little.
 */
@property (nonatomic, readonly, strong) NSView *viewForKeyViewLoop;

@end

NS_ASSUME_NONNULL_END
