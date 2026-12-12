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

@class DEPatchIndexPathModel;

NS_ASSUME_NONNULL_BEGIN

/// How a column's cells look.
typedef NS_ENUM(NSUInteger, DEHUDTableColumnStyle) {
  /// Dim monospaced digits: times, indices, positions.
  DEHUDTableColumnStyleMetric,
  /// Secondary text: the names of patches, layers and assets.
  DEHUDTableColumnStyleName,
  /// Primary monospaced text that wraps, growing its row to fit: logged values and messages. Errors and warnings are
  /// colored.
  DEHUDTableColumnStyleValue,
  /// Primary text.
  DEHUDTableColumnStyleText,
  /// The row's image.
  DEHUDTableColumnStyleImage,
  /// A checkbox when the row has a check for the column, otherwise the row's image, such as a status icon.
  DEHUDTableColumnStyleCheckbox,
};

/// The identifier of the first column when the table shows a clock: each row's time, or its frame when chosen.
extern NSUserInterfaceItemIdentifier const DEHUDTableClockColumn;

D_FINAL_CLASS
@interface DEHUDTableColumn : NSObject
D_INIT_AND_NEW_UNAVAILABLE
- (instancetype)initWithIdentifier:(NSUserInterfaceItemIdentifier)identifier
                             title:(NSString *)title
                             width:(CGFloat)width
                             style:(DEHUDTableColumnStyle)style NS_DESIGNATED_INITIALIZER;
+ (instancetype)columnWithIdentifier:(NSUserInterfaceItemIdentifier)identifier
                               title:(NSString *)title
                               width:(CGFloat)width
                               style:(DEHUDTableColumnStyle)style;
@property (nonatomic, readonly, copy) NSUserInterfaceItemIdentifier identifier;
@property (nonatomic, readonly, copy) NSString *title;
@property (nonatomic, readonly) CGFloat width;
@property (nonatomic, readonly) DEHUDTableColumnStyle style;
@end

/// One row: its cells by column identifier, and what double-clicking it shows.
@interface DEHUDTableRow : NSObject
/// Orders rows when the table is sorted by its first column; rows arrive in this order.
@property (nonatomic, assign) uint64_t sequence;
/// The checklist item the row belongs to, such as one patch; empty for rows that are always shown.
@property (nonatomic, copy) NSString *itemKey;
@property (nonatomic, copy) NSString *itemName;
@property (nonatomic, copy) NSDictionary<NSUserInterfaceItemIdentifier, NSString *> *cells;
/// Help shown when hovering a column's cell.
@property (nonatomic, copy) NSDictionary<NSUserInterfaceItemIdentifier, NSString *> *toolTips;
/// Whether a Checkbox column's checkbox is checked; a row without one shows its image instead.
@property (nonatomic, copy) NSDictionary<NSUserInterfaceItemIdentifier, NSNumber *> *checks;
/// Values a column sorts by instead of its text, such as byte counts.
@property (nonatomic, copy) NSDictionary<NSUserInterfaceItemIdentifier, NSNumber *> *sortValues;
@property (nonatomic, strong, nullable) NSImage *image;
@property (nonatomic, assign) int64_t frame;
@property (nonatomic, assign) NSTimeInterval time;
/// Red for errors, orange for warnings, in Value columns.
@property (nonatomic, assign) BOOL error;
@property (nonatomic, assign) BOOL warning;
/// A message from Origami rather than from the prototype, shown dimmed and never hidden by the checklist.
@property (nonatomic, assign) BOOL system;
@property (nonatomic, strong, nullable) DEPatchIndexPathModel *patchPath;
/// Paths double-clicking a particular column shows instead of patchPath.
@property (nonatomic, copy) NSDictionary<NSUserInterfaceItemIdentifier, DEPatchIndexPathModel *> *columnPaths;
@property (nonatomic, strong, nullable) id representedObject;
/// What dragging the row out of the table carries, such as a file URL; rows without one don't drag.
@property (nonatomic, strong, nullable) id<NSPasteboardWriting> pasteboardWriter;
@end

/// What a table shows, set once.
D_FINAL_CLASS
@interface DEHUDTableConfiguration : NSObject
D_INIT_AND_NEW_UNAVAILABLE
- (instancetype)initWithColumns:(NSArray<DEHUDTableColumn *> *)columns
                checklistColumn:(nullable NSUserInterfaceItemIdentifier)checklistColumn
                       itemNoun:(NSString *)itemNoun
             emptyChecklistText:(NSString *)emptyChecklistText
                   filterColumn:(NSUserInterfaceItemIdentifier)filterColumn
                 flexibleColumn:(NSUserInterfaceItemIdentifier)flexibleColumn
                      emptyText:(NSString *)emptyText
                     showsClear:(BOOL)showsClear NS_DESIGNATED_INITIALIZER;
@property (nonatomic, readonly, copy) NSArray<DEHUDTableColumn *> *columns;
@property (nonatomic, readonly, copy, nullable) NSUserInterfaceItemIdentifier checklistColumn;
@property (nonatomic, readonly, copy) NSString *itemNoun;
@property (nonatomic, readonly, copy) NSString *emptyChecklistText;
@property (nonatomic, readonly, copy) NSUserInterfaceItemIdentifier filterColumn;
/// The column that grows and shrinks with the table so the columns fit its width; the others keep their widths.
@property (nonatomic, readonly, copy) NSUserInterfaceItemIdentifier flexibleColumn;
@property (nonatomic, readonly, copy) NSString *emptyText;
@property (nonatomic, readonly) BOOL showsClear;
@end

/**
 The table the HUD's data tabs share: a toolbar row over sortable, resizable columns, in its own layout container so it
 sizes itself wherever it's placed. Above its columns sit a Time/Frame menu (when the first column is the clock), a
 checklist that shows or hides rows by item, and a filter; Clear is on the right. New rows are inserted where they sort
 and the oldest trimmed, without redrawing the rest; in arrival order the table follows new rows while it's scrolled to
 the bottom with nothing selected. Double-clicking a row shows its patch; ⌘C copies the selected rows as tab-separated text.
 Each tab sets only the handlers it needs.
 */
@interface DEHUDTableController : NSViewController

D_INIT_AND_NEW_UNAVAILABLE
D_INIT_WITH_CODER_AND_NIB_NAME_UNAVAILABLE

- (instancetype)initWithConfiguration:(DEHUDTableConfiguration *)configuration NS_DESIGNATED_INITIALIZER;

/// Double-clicking a row, or a column with its own path, asks to show that patch.
@property (nonatomic, copy, nullable) void (^onActivatePatch)(DEPatchIndexPathModel *patchPath);
@property (nonatomic, copy, nullable) void (^onSelectRows)(NSArray<DEHUDTableRow *> *rows);
/// Clear emptied the table.
@property (nonatomic, copy, nullable) void (^onClear)(void);
/// A Checkbox column's checkbox was clicked; `checked` is its new state.
@property (nonatomic, copy, nullable) void (^onToggleCheck)
  (DEHUDTableRow *row, NSUserInterfaceItemIdentifier column, BOOL checked);
/// Adds to the pasteboard of a drag of these rows, after their pasteboard writers.
@property (nonatomic, copy, nullable) void (^onDragRows)(NSArray<DEHUDTableRow *> *rows, NSPasteboard *pasteboard);
/// A row came on screen, or left it, for loading what a row shows only while it can be seen.
@property (nonatomic, copy, nullable) void (^onShowRow)(DEHUDTableRow *row);
@property (nonatomic, copy, nullable) void (^onHideRow)(DEHUDTableRow *row);

/// Adds rows after the ones there; the oldest are trimmed past the most rows a table keeps.
- (void)appendRows:(NSArray<DEHUDTableRow *> *)rows;
/// Replaces every row, keeping the selection of rows with the same sequence.
- (void)replaceRows:(NSArray<DEHUDTableRow *> *)rows;
/// Redraws rows whose cells or image changed.
- (void)reloadRows:(NSArray<DEHUDTableRow *> *)rows;
/// Handles a key as the table does, such as arrow keys arriving at a Quick Look panel.
- (void)tableKeyDown:(NSEvent *)event;

@end

NS_ASSUME_NONNULL_END
