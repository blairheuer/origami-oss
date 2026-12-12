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

@class DEJNode;
@protocol DEJOpaqueValueProvider;

NS_ASSUME_NONNULL_BEGIN

#pragma mark - Cell View Delegate

/**
 * Delegate protocol for handling cell editing events.
 */
@protocol DEJCellViewDelegate <NSObject>

/// Called when the user edits a node's key.
- (void)cellViewDidChangeKey:(NSString *)newKey forNode:(DEJNode *)node;

/// Called when the user changes a node's type.
- (void)cellViewDidChangeType:(NSInteger)newType forNode:(DEJNode *)node;

/// Called when the user edits a node's value.
- (void)cellViewDidChangeValue:(id)newValue forNode:(DEJNode *)node;

@end

#pragma mark - Key Cell View

/**
 * Cell view for the Key column.
 *
 * Displays an editable text field for object children,
 * or a read-only index label for array children.
 */
@interface DEJKeyCellView : NSTableCellView <NSTextFieldDelegate>

/// The node this cell displays.
@property (nullable, nonatomic, weak) DEJNode *node;

/// Delegate for handling edits.
@property (nullable, nonatomic, weak) id<DEJCellViewDelegate> delegate;

/// Whether the cell is in read-only mode.
@property (nonatomic, getter=isReadOnly, assign) BOOL readOnly;

/// Updates the cell to display the given node.
- (void)configureWithNode:(DEJNode *)node;

@end

/**
 * Cell view for the Type column.
 *
 * Displays an NSPopUpButton allowing the user to change the node's type.
 * In read-only mode, displays a plain label instead.
 */
@interface DEJTypeCellView : NSTableCellView

/// The node this cell displays.
@property (nullable, nonatomic, weak) DEJNode *node;

/// Delegate for handling edits.
@property (nullable, nonatomic, weak) id<DEJCellViewDelegate> delegate;

/// Provider for rendering opaque (non-JSON) values.
@property (nullable, nonatomic, weak) id<DEJOpaqueValueProvider> opaqueValueProvider;

/// The popup button for type selection (nil in read-only mode).
@property (nullable, nonatomic, readonly, strong) NSPopUpButton *popUpButton;

/// Whether the cell is in read-only mode.
@property (nonatomic, getter=isReadOnly, assign) BOOL readOnly;

/// Updates the cell to display the given node.
- (void)configureWithNode:(DEJNode *)node;

@end

#pragma mark - Value Cell View

/**
 * Cell view for the Value column.
 *
 * Displays:
 * - Editable text field for String and Number types
 * - Popup button for Boolean type (true/false)
 * - Read-only label for Object, Array, and Null types
 *
 * In read-only mode, all values display as non-editable labels.
 *
 * For values that overflow the available cell width, an arrow.forward.circle
 * SF Symbol indicator is shown. Clicking the cell opens a popover with a
 * full-size NSTextView for comfortable viewing/editing.
 */
@interface DEJValueCellView : NSTableCellView <NSTextFieldDelegate>

/// The node this cell displays.
@property (nullable, nonatomic, weak) DEJNode *node;

/// Delegate for handling edits.
@property (nullable, nonatomic, weak) id<DEJCellViewDelegate> delegate;

/// Provider for rendering opaque (non-JSON) values.
@property (nullable, nonatomic, weak) id<DEJOpaqueValueProvider> opaqueValueProvider;

/// Whether the cell is in read-only mode.
@property (nonatomic, getter=isReadOnly, assign) BOOL readOnly;

/// Whether the displayed value text is truncated (overflows the cell width).
@property (nonatomic, readonly, getter=isTruncated) BOOL truncated;

/// The current plugin editor view, if a plugin is rendering this cell's value.
@property (nullable, nonatomic, readonly, strong) NSView *pluginEditorView;

/// Updates the cell to display the given node.
- (void)configureWithNode:(DEJNode *)node;

/// Shows the overflow popover for viewing/editing large text.
/// Called by DEJOutlineViewController when the user double-clicks a truncated value cell.
- (void)showOverflowPopover;

/// Shows a popover with the full-size image for opaque nodes with image thumbnails.
/// Called by DEJOutlineViewController when the user double-clicks an opaque image cell.
- (void)showFullImagePopover;

@end

NS_ASSUME_NONNULL_END
