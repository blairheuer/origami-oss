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

/// A tab item that displays an SF Symbol icon.
/// When selected, a tinted bottom bar is shown and the icon is tinted.
@interface DEJTabItem : NSView

- (instancetype)initWithSystemSymbolName:(NSString *)systemSymbolName
                accessibilityDescription:(NSString *)accessibilityDescription
                                 content:(NSView *)content NS_DESIGNATED_INITIALIZER;
- (instancetype)initWithFrame:(NSRect)frameRect NS_UNAVAILABLE;
- (instancetype)initWithCoder:(NSCoder *)coder NS_UNAVAILABLE;

/// Whether this tab item is currently selected.
@property (nonatomic, getter=isSelected, assign) BOOL selected;

/// The tint color applied when the tab is selected.
@property (nullable, nonatomic, copy) NSColor *tintColor;

/// The content view to display when this tab is active.
@property (nonatomic, readonly) NSView *contentView;

/// Sets the target/action for when this tab item is clicked.
- (void)setTarget:(nullable id)target action:(nullable SEL)action;

@end

NS_ASSUME_NONNULL_END
