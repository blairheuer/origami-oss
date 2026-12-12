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
@protocol DEJRowViewDelegate;

NS_ASSUME_NONNULL_BEGIN

/**
 * Custom row view for the JSON outline view.
 *
 * Displays add (+) and delete (-) buttons that appear on hover.
 * Uses SF Symbols for modern macOS appearance.
 * Supports search highlighting with yellow background for matches.
 */
@interface DEJRowView : NSTableRowView

/// The node associated with this row.
@property (nullable, nonatomic, weak) DEJNode *node;

/// Delegate for handling add/delete actions.
@property (nullable, nonatomic, weak) id<DEJRowViewDelegate> delegate;

/// Whether this row is a search match (displays yellow background).
@property (nonatomic, assign) BOOL isSearchMatch;

/// Whether this row is the current highlighted search match (displays orange background).
@property (nonatomic, assign) BOOL isCurrentSearchMatch;

/// Whether the row is in read-only mode (hides add/delete buttons).
@property (nonatomic, getter=isReadOnly, assign) BOOL readOnly;

/// Shows the add/delete buttons without animation (called by controller for global hover management).
- (void)showButtonsImmediately;

/// Hides the add/delete buttons without animation (called by controller for global hover management).
- (void)hideButtonsImmediately;

@end

#pragma mark - Row View Delegate

/**
 * Delegate protocol for handling row view actions.
 */
@protocol DEJRowViewDelegate <NSObject>

/// Called when the user clicks the add button.
/// @param node The node on which add was triggered.
- (void)rowViewDidClickAdd:(DEJNode *)node;

/// Called when the user clicks the delete button.
/// @param node The node to delete.
- (void)rowViewDidClickDelete:(DEJNode *)node;

/// Called when the mouse enters a row (for global hover coordination).
/// @param rowView The row view that was entered.
- (void)rowViewDidBeginHover:(DEJRowView *)rowView;

/// Called when the mouse exits a row (for global hover coordination).
/// @param rowView The row view that was exited.
- (void)rowViewDidEndHover:(DEJRowView *)rowView;

@end

NS_ASSUME_NONNULL_END
