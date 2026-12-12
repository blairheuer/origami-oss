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
#import <ViewUtils/DEControlState.h>

NS_ASSUME_NONNULL_BEGIN

D_FINAL_CLASS
@interface DEInspectorPopupButton : DEControl <DEUIWithSizeConstraints>

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithFrame:(CGRect)frame NS_DESIGNATED_INITIALIZER;
D_INIT_WITH_CODER_UNAVAILABLE

- (NSColor *)borderColorForState:(DEControlState)state;
- (void)setBorderColor:(NSColor *)color forState:(DEControlState)state;

- (NSColor *)backgroundColorForState:(DEControlState)state;
- (void)setBackgroundColor:(NSColor *)color forState:(DEControlState)state;

- (NSColor *)arrowsColorForState:(DEControlState)state;
- (void)setArrowsColor:(NSColor *)color forState:(DEControlState)state;

@property (nonatomic, readwrite, strong) NSColor *textColor;

- (void)addItemWithTitle:(NSString *)title;
- (void)addItemsWithTitles:(NSArray<NSString *> *)itemTitles;
- (void)addItemsWithTitlesAndTooltipIndex:(NSArray<NSString *> *)itemTitles;
- (void)insertItemWithTitle:(NSString *)title atIndex:(NSInteger)index;

- (void)removeItemWithTitle:(NSString *)title;
- (void)removeItemAtIndex:(NSInteger)index;
- (void)removeAllItems;

@property (atomic, strong) NSMenu *menu;

- (NSInteger)indexOfItemWithRepresentedObject:(nullable id)representedObject;

- (void)selectItem:(nullable NSMenuItem *)item;

- (void)selectItemAtIndex:(NSInteger)index;

@property (atomic, readonly, assign) NSInteger selectedIndex;
@property (nullable, atomic, readonly, strong) NSMenuItem *selectedItem;

// If this is set then the control will show "Multiple"
@property (nonatomic, assign) BOOL mixed;
@property (nonatomic, assign) BOOL unsupportedSelection;

/**
 Ugly, but forwarding -nextKeyView, -previousKeyView to the underlying NSPopupButton causes an overrelease deep in
 AppKit when views are removed from superview.

 So... we need to leak the implementation detail and cry a little.
 */
@property (nonatomic, readonly, strong) NSView *viewForKeyViewLoop;

@end

NS_ASSUME_NONNULL_END
