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

@protocol DEJOpaqueValueProvider;
@class DEJDocument;
@class DEJNode;

NS_ASSUME_NONNULL_BEGIN

/// Column identifiers for the outline view
extern NSUserInterfaceItemIdentifier const DEJOutlineColumnKey;
extern NSUserInterfaceItemIdentifier const DEJOutlineColumnType;
extern NSUserInterfaceItemIdentifier const DEJOutlineColumnValue;

/// Pasteboard type for copying JSON nodes
extern NSPasteboardType const DEJNodePasteboardType;

/// Controls whether JSON Path filtering runs synchronously or on a background queue.
typedef NS_ENUM(NSInteger, DEJFilterExecutionMode) {
  /// Filtering runs synchronously on main thread (default, current behavior)
  DEJFilterExecutionModeMainThread = 0,
  /// Filtering runs asynchronously on a background queue
  DEJFilterExecutionModeBackground = 1,
};

/**
 * View controller that displays a JSON document in a three-column outline view.
 *
 * The three columns are:
 * - Key: The property name (or array index for array children)
 * - Type: The JSON type (Object, Array, String, Number, Boolean, Null)
 * - Value: The value (or item count for containers)
 *
 * This controller acts as both the data source and delegate for the outline view.
 */
@interface DEJOutlineViewController : NSViewController <NSMenuItemValidation>

/// The document being displayed. Setting this reloads the outline view.
@property (nullable, nonatomic, strong) DEJDocument *document;

/// Whether the view is in read-only mode. When YES, editing is disabled and the UI is optimized for viewing.
/// Disables: key/type/value editing, add/delete buttons, drag & drop, cut/paste/duplicate.
/// Keeps working: copy, search, expand/collapse, JSON Path filtering.
@property (nonatomic, getter=isReadOnly, assign) BOOL readOnly;

/// Provider for rendering opaque (non-JSON) values in cell views.
@property (nullable, nonatomic, weak) id<DEJOpaqueValueProvider> opaqueValueProvider;

/// The outline view displaying the JSON tree.
@property (nonatomic, readonly, strong) NSOutlineView *outlineView;

/// Whether an undo operation is available.
@property (nonatomic, readonly) BOOL canUndo;

/// Whether a redo operation is available.
@property (nonatomic, readonly) BOOL canRedo;

/// Expands all items in the outline view.
- (void)expandAll;

/// Collapses all items in the outline view.
- (void)collapseAll;

/// Reloads the outline view from the current document.
- (void)reloadData;

/// Commits any pending edits from the active editor (e.g. syncs text editor content back to the document).
/// Call this before reading the document to ensure it reflects the latest user edits.
- (void)commitPendingEdits;

#pragma mark - Undo Support

/// Performs an undo operation if available.
- (IBAction)undo:(nullable id)sender;

/// Performs a redo operation if available.
- (IBAction)redo:(nullable id)sender;

#pragma mark - Clipboard Support

/// Returns the currently selected node, or nil if no selection.
- (nullable DEJNode *)selectedNode;

/// Returns YES if there is valid pasteable content in the pasteboard.
- (BOOL)canPaste;

/// Copies the selected node to the pasteboard.
- (IBAction)copy:(nullable id)sender;

/// Cuts the selected node (copies and deletes).
- (IBAction)cut:(nullable id)sender;

/// Pastes a node from the pasteboard.
- (IBAction)paste:(nullable id)sender;

/// Duplicates the selected node as a sibling.
- (IBAction)duplicate:(nullable id)sender;

#pragma mark - Search Support

/// The search field for searching keys and values.
@property (nonatomic, readonly, strong) NSSearchField *searchField;

/// The JSON Path filter field for filtering nodes by path expression.
@property (nonatomic, readonly, strong) NSTextField *jsonPathField;

/// Whether the outline view starts collapsed when a document is loaded. Defaults to YES.
@property (nonatomic, assign) BOOL startsCollapsed;

/// The tab index to select when the view first loads. 0 = Table, 1 = Text. Defaults to 0.
@property (nonatomic, assign) NSUInteger initialTabIndex;

/// Called when the user switches tabs. The block receives the newly selected tab index.
@property (nullable, nonatomic, copy) void (^tabIndexDidChange)(NSUInteger index);

/// Controls where JSON Path filtering executes. Default is DEJFilterExecutionModeMainThread.
/// Set to DEJFilterExecutionModeBackground to run filtering on a background queue (experimental).
@property (nonatomic, assign) DEJFilterExecutionMode filterExecutionMode;

#pragma mark - JSON Path Filtering

/// Clears the JSON Path filter.
- (void)clearJsonPathFilter;

#pragma mark - Fast Collapse/Expand (Performance)

/// Nodes that are "manually collapsed" via data source, bypassing NSOutlineView's expensive recursive collapse.
@property (nonatomic, readonly, strong) NSMutableSet<DEJNode *> *manuallyCollapsedNodes;

/// Collapses an item by hiding its children from the data source, bypassing NSOutlineView's
/// expensive recursive collapse. Much faster for large trees.
- (void)fastCollapseItem:(nullable DEJNode *)item;

/// Expands a manually-collapsed item by restoring its children to the data source.
- (void)fastExpandItem:(nullable DEJNode *)item;

/// Shows the search field and gives it focus (Cmd+F).
- (IBAction)performFindPanelAction:(nullable id)sender;

/// Navigates to the next search match (Cmd+G).
- (IBAction)findNext:(nullable id)sender;

/// Navigates to the previous search match (Cmd+Shift+G).
- (IBAction)findPrevious:(nullable id)sender;

@end

NS_ASSUME_NONNULL_END
