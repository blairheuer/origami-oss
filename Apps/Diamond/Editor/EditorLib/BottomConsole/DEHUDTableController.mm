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

#import "DEHUDTableController.h"

#include <algorithm>
#include <cmath>

#import <DYDesktop/DYContainerView+Subclass.h>
#import <Model/DEPatchIndexPathModel.h>
#import <Utils/DESafeAccess.h>
#import <Utils/NSArray+DAdditions.h>

NS_ASSUME_NONNULL_BEGIN

NSUserInterfaceItemIdentifier const DEHUDTableClockColumn = @"clock";

/// The most rows a table keeps; the oldest are dropped first, a batch at a time.
static const NSUInteger kDEHUDTableMaximumRows = 1000;
static const NSUInteger kDEHUDTableTrimBatch = 100;
static const CGFloat kDEHUDTableFontSize = 12;
static const CGFloat kDEHUDTableToolbarHeight = 30;
static const CGFloat kDEHUDTableRowHeight = 18;
static const CGFloat kDEHUDTableImageRowHeight = 24;
/// The tallest a wrapped row grows, in lines.
static const CGFloat kDEHUDTableMaximumLines = 20;

@implementation DEHUDTableColumn

- (instancetype)initWithIdentifier:(NSUserInterfaceItemIdentifier)identifier
                             title:(NSString *)title
                             width:(CGFloat)width
                             style:(DEHUDTableColumnStyle)style
{
  self = [super init];
  if (self) {
    _identifier = [identifier copy];
    _title = [title copy];
    _width = width;
    _style = style;
  }
  return self;
}

+ (instancetype)columnWithIdentifier:(NSUserInterfaceItemIdentifier)identifier
                               title:(NSString *)title
                               width:(CGFloat)width
                               style:(DEHUDTableColumnStyle)style
{
  return [[self alloc] initWithIdentifier:identifier title:title width:width style:style];
}

@end

@implementation DEHUDTableRow

- (instancetype)init
{
  self = [super init];
  if (self) {
    _itemKey = @"";
    _itemName = @"";
    _cells = @{};
    _sortValues = @{};
    _toolTips = @{};
    _checks = @{};
    _columnPaths = @{};
  }
  return self;
}

@end

@implementation DEHUDTableConfiguration

- (instancetype)initWithColumns:(NSArray<DEHUDTableColumn *> *)columns
                checklistColumn:(nullable NSUserInterfaceItemIdentifier)checklistColumn
                       itemNoun:(NSString *)itemNoun
             emptyChecklistText:(NSString *)emptyChecklistText
                   filterColumn:(NSUserInterfaceItemIdentifier)filterColumn
                 flexibleColumn:(NSUserInterfaceItemIdentifier)flexibleColumn
                      emptyText:(NSString *)emptyText
                     showsClear:(BOOL)showsClear
{
  self = [super init];
  if (self) {
    _columns = [columns copy];
    _checklistColumn = [checklistColumn copy];
    _itemNoun = [itemNoun copy];
    _emptyChecklistText = [emptyChecklistText copy];
    _filterColumn = [filterColumn copy];
    _flexibleColumn = [flexibleColumn copy];
    _emptyText = [emptyText copy];
    _showsClear = showsClear;
  }
  return self;
}

@end

/// Sorts rows by a column's sort values when both rows have one, otherwise by its text the way people read it.
static NSSortDescriptor *_sortDescriptorForColumn(NSUserInterfaceItemIdentifier identifier)
{
  return [NSSortDescriptor
    sortDescriptorWithKey:@"self"
                ascending:YES
               comparator:^NSComparisonResult(DEHUDTableRow *first, DEHUDTableRow *second) {
                 NSNumber *const firstValue = first.sortValues[identifier];
                 NSNumber *const secondValue = second.sortValues[identifier];
                 if (firstValue && secondValue) {
                   return [firstValue compare:secondValue];
                 }
                 return [first.cells[identifier] ?: @"" localizedStandardCompare:second.cells[identifier] ?: @""];
               }];
}

/// Orders two rows the way sorting by `descriptors` does.
static NSComparator _comparatorOfSortDescriptors(NSArray<NSSortDescriptor *> *descriptors)
{
  return ^NSComparisonResult(id first, id second) {
    for (NSSortDescriptor *descriptor in descriptors) {
      const NSComparisonResult result = [descriptor compareObject:first toObject:second];
      if (result != NSOrderedSame) {
        return result;
      }
    }
    return NSOrderedSame;
  };
}

static NSString *_clockTitle(BOOL frames)
{
  return frames ? NSLocalizedString(@"Frame", @"HUD table clock column showing each row's frame number")
                : NSLocalizedString(@"Time", @"HUD table clock column showing each row's time in seconds");
}

static NSPopUpButton *_pullDown(void)
{
  NSPopUpButton *const button = [[NSPopUpButton alloc] initWithFrame:CGRectZero pullsDown:YES];
  button.controlSize = NSControlSizeSmall;
  button.font = [NSFont systemFontOfSize:NSFont.smallSystemFontSize];
  button.bezelStyle = NSBezelStyleInline;
  return button;
}

static NSButton *_inlineButton(NSString *title, id target, SEL action)
{
  NSButton *const button = [NSButton buttonWithTitle:title target:target action:action];
  button.bezelStyle = NSBezelStyleInline;
  button.controlSize = NSControlSizeSmall;
  button.font = [NSFont systemFontOfSize:NSFont.smallSystemFontSize];
  return button;
}

@interface DEHUDTableController () <NSTableViewDataSource, NSTableViewDelegate, NSSearchFieldDelegate>
- (void)_layoutContent;
- (void)_measureAllRows;
@end

/// Holds the toolbar and table, and has the controller place them whenever it lays out.
@interface _DEHUDTableContentView : NSView
@property (nonatomic, weak, nullable) DEHUDTableController *controller;
@end

@implementation _DEHUDTableContentView

- (void)layout
{
  [super layout];
  [_controller _layoutContent];
}

- (void)viewDidEndLiveResize
{
  [super viewDidEndLiveResize];
  [_controller _measureAllRows];
}

@end

@implementation DEHUDTableController {
  DEHUDTableConfiguration *_configuration;
  NSDictionary<NSUserInterfaceItemIdentifier, DEHUDTableColumn *> *_columnsByIdentifier;
  /// Every row, in arrival order.
  NSMutableArray<DEHUDTableRow *> *_rows;
  /// The rows that pass the checklist and the filter, in the table's order: what the table shows.
  NSMutableArray<DEHUDTableRow *> *_shownRows;
  NSMutableArray<NSString *> *_itemKeys;
  NSMutableDictionary<NSString *, NSString *> *_itemNames;
  NSMutableSet<NSString *> *_hiddenKeys;
  /// Each row's height for the wrapping column at `_measuredWidth`; entries go with their rows.
  NSMapTable<DEHUDTableRow *, NSNumber *> *_rowHeights;
  // The row each row view on screen shows, so onHideRow knows which row left.
  NSMapTable<NSTableRowView *, DEHUDTableRow *> *_rowsOnScreen;
  _DEHUDTableContentView *_contentView;
  NSTableView *_table;
  NSScrollView *_scrollView;
  NSPopUpButton *_clockButton;
  NSPopUpButton *_checklistButton;
  NSSearchField *_searchField;
  NSButton *_clearButton;
  NSTextField *_emptyLabel;
  NSUserInterfaceItemIdentifier _wrappingColumn;
  CGFloat _measuredWidth;
  CGFloat _fittedWidth;
  CGFloat _scrolledX;
  BOOL _fitting;
  BOOL _showsClock;
  BOOL _showsFrames;
}

- (instancetype)initWithConfiguration:(DEHUDTableConfiguration *)configuration
{
  self = [super initWithNibName:nil bundle:nil];
  if (self) {
    _configuration = configuration;
    NSMutableDictionary<NSUserInterfaceItemIdentifier, DEHUDTableColumn *> *const columns =
      [NSMutableDictionary dictionary];
    for (DEHUDTableColumn *column in configuration.columns) {
      columns[column.identifier] = column;
    }
    _columnsByIdentifier = columns;
    _wrappingColumn =
      [configuration.columns de_firstObjectPassingTest:^BOOL(DEHUDTableColumn *column, NSUInteger index, BOOL *stop) {
        return column.style == DEHUDTableColumnStyleValue;
      }].identifier;
    _showsClock = [configuration.columns.firstObject.identifier isEqualToString:DEHUDTableClockColumn];
    _rows = [NSMutableArray array];
    _shownRows = [NSMutableArray array];
    _itemKeys = [NSMutableArray array];
    _itemNames = [NSMutableDictionary dictionary];
    _hiddenKeys = [NSMutableSet set];
    _rowHeights = [NSMapTable weakToStrongObjectsMapTable];
    _rowsOnScreen = [NSMapTable weakToStrongObjectsMapTable];
  }
  return self;
}

- (void)loadView
{
  _contentView = [_DEHUDTableContentView new];
  _contentView.controller = self;
  _table = [self _makeTable];
  _scrollView = [NSScrollView new];
  _scrollView.hasVerticalScroller = YES;
  _scrollView.hasHorizontalScroller = YES;
  _scrollView.autohidesScrollers = YES;
  _scrollView.documentView = _table;
  _scrollView.contentView.postsBoundsChangedNotifications = YES;
  [_contentView addSubview:_scrollView];

  if (_showsClock) {
    _clockButton = _pullDown();
    _clockButton.toolTip =
      NSLocalizedString(@"Show each row's time in seconds since the prototype started, or its frame number",
                        @"HUD table tooltip of the Time/Frame menu");
    [_contentView addSubview:_clockButton];
    [self _rebuildClockMenu];
  }
  if (_configuration.checklistColumn) {
    _checklistButton = _pullDown();
    [_contentView addSubview:_checklistButton];
    [self _rebuildChecklist];
  }
  _searchField = [NSSearchField new];
  _searchField.controlSize = NSControlSizeSmall;
  _searchField.font = [NSFont systemFontOfSize:NSFont.smallSystemFontSize];
  _searchField.placeholderString = NSLocalizedString(@"Filter", @"HUD table filter field placeholder");
  _searchField.sendsSearchStringImmediately = YES;
  _searchField.focusRingType = NSFocusRingTypeNone;
  _searchField.delegate = self;
  [_contentView addSubview:_searchField];
  if (_configuration.showsClear) {
    _clearButton =
      _inlineButton(NSLocalizedString(@"Clear", @"HUD table button that removes every row"), self, @selector(_clear:));
    [_contentView addSubview:_clearButton];
  }
  _emptyLabel = [NSTextField labelWithString:_configuration.emptyText];
  _emptyLabel.textColor = NSColor.secondaryLabelColor;
  _emptyLabel.font = [NSFont systemFontOfSize:kDEHUDTableFontSize];
  [_contentView addSubview:_emptyLabel];

  [NSNotificationCenter.defaultCenter addObserver:self
                                         selector:@selector(_columnDidResize:)
                                             name:NSTableViewColumnDidResizeNotification
                                           object:_table];
  [NSNotificationCenter.defaultCenter addObserver:self
                                         selector:@selector(_tableDidScroll:)
                                             name:NSViewBoundsDidChangeNotification
                                           object:_scrollView.contentView];
  DYContainerView *const container = [[DYContainerView alloc] initWithFrame:CGRectZero];
  DYNode *const contentNode = [[DYNode alloc] initWithView:(id<DYViewProtocol>)_contentView];
  contentNode.size = [DYSize Same:[DYDimension Grow]];
  [container.root addChild:contentNode];
  self.view = container;
  [self _rearrangeRows];
}

- (NSTableView *)_makeTable
{
  NSTableView *const table = [[NSTableView alloc] initWithFrame:CGRectZero];
  table.usesAlternatingRowBackgroundColors = YES;
  table.allowsMultipleSelection = YES;
  table.allowsColumnReordering = NO;
  table.allowsTypeSelect = NO;
  table.columnAutoresizingStyle = NSTableViewNoColumnAutoresizing;
  table.style = NSTableViewStylePlain;
  table.intercellSpacing = NSMakeSize(8, 2);
  table.rowHeight = kDEHUDTableRowHeight;
  for (DEHUDTableColumn *spec in _configuration.columns) {
    NSTableColumn *const column = [[NSTableColumn alloc] initWithIdentifier:spec.identifier];
    column.title = spec.title;
    column.width = spec.width;
    column.minWidth = std::min<CGFloat>(36, spec.width);
    column.resizingMask = NSTableColumnUserResizingMask;
    switch (spec.style) {
      case DEHUDTableColumnStyleImage:
        table.rowHeight = kDEHUDTableImageRowHeight;
        break;
      case DEHUDTableColumnStyleCheckbox: {
        NSUserInterfaceItemIdentifier const identifier = spec.identifier;
        column.sortDescriptorPrototype = [NSSortDescriptor
          sortDescriptorWithKey:@"self"
                      ascending:NO
                     comparator:^NSComparisonResult(DEHUDTableRow *first, DEHUDTableRow *second) {
                       return [@(first.checks[identifier].boolValue) compare:@(second.checks[identifier].boolValue)];
                     }];
        break;
      }
      case DEHUDTableColumnStyleMetric:
      case DEHUDTableColumnStyleName:
      case DEHUDTableColumnStyleValue:
      case DEHUDTableColumnStyleText:
      default:
        column.sortDescriptorPrototype = [spec.identifier isEqualToString:DEHUDTableClockColumn]
          ? [NSSortDescriptor sortDescriptorWithKey:@"sequence" ascending:YES]
          : _sortDescriptorForColumn(spec.identifier);
        break;
    }
    [table addTableColumn:column];
  }
  table.dataSource = self;
  table.delegate = self;
  table.target = self;
  table.doubleAction = @selector(_doubleClickRow:);
  [table setDraggingSourceOperationMask:NSDragOperationCopy forLocal:NO];
  NSSortDescriptor *const arrivalOrder = table.tableColumns.firstObject.sortDescriptorPrototype;
  if (_showsClock && arrivalOrder) {
    table.sortDescriptors = @[ arrivalOrder ];
  }
  return table;
}

- (void)dealloc
{
  [NSNotificationCenter.defaultCenter removeObserver:self];
}

#pragma mark - Layout

- (void)_layoutContent
{
  const CGRect bounds = _contentView.bounds;
  const CGFloat toolbarY = bounds.size.height - kDEHUDTableToolbarHeight;
  _scrollView.frame = CGRectMake(0, 0, bounds.size.width, toolbarY);
  if (_scrollView.contentView.bounds.size.width != _fittedWidth) {
    [self _fitColumns];
  }

  auto place = [toolbarY](NSView *view, CGFloat x, CGFloat width) {
    const CGFloat height = view.fittingSize.height;
    view.frame = CGRectMake(
      x, toolbarY + std::round((kDEHUDTableToolbarHeight - height) / 2), std::max<CGFloat>(0, width), height);
  };
  const CGFloat spacing = 6;
  CGFloat right = bounds.size.width - 8;
  if (_clearButton) {
    const CGFloat width = _clearButton.fittingSize.width;
    right -= width;
    place(_clearButton, right, width);
    right -= spacing;
  }
  // Each control sits over its column, left to right, without overlapping the one before it.
  NSMutableArray<NSArray *> *const controls = [NSMutableArray array];
  for (NSArray *pair in @[
         @[ _clockButton ?: NSNull.null, DEHUDTableClockColumn ],
         @[ _checklistButton ?: NSNull.null, _configuration.checklistColumn ?: @"" ],
         @[ _searchField, _configuration.filterColumn ],
       ]) {
    NSView *const control = DESafeCastToClass(pair.firstObject, NSView);
    const NSInteger index = [_table columnWithIdentifier:pair.lastObject];
    if (control && index >= 0) {
      const CGRect rect = CGRectOffset([_table rectOfColumn:index], -_scrollView.contentView.bounds.origin.x, 0);
      [controls addObject:@[ control, [NSValue valueWithRect:rect] ]];
    }
  }
  [controls sortUsingComparator:^NSComparisonResult(NSArray *first, NSArray *second) {
    return [@(CGRectGetMinX([first.lastObject rectValue])) compare:@(CGRectGetMinX([second.lastObject rectValue]))];
  }];
  CGFloat leftEdge = 0;
  for (NSArray *pair in controls) {
    NSView *const control = pair.firstObject;
    const CGRect column = [pair.lastObject rectValue];
    const CGFloat x = std::max(leftEdge, CGRectGetMinX(column));
    const CGFloat width = CGRectGetMaxX(column) - x;
    place(control, x, std::min(control == _searchField ? std::min<CGFloat>(240, width) : width, right - x));
    leftEdge = CGRectGetMaxX(control.frame) + spacing;
  }

  const CGSize emptySize = _emptyLabel.fittingSize;
  _emptyLabel.frame = CGRectMake(16, toolbarY - 28 - emptySize.height, emptySize.width, emptySize.height);
}

/// Sizes the flexible column so the columns fill the visible width, down to its minimum.
- (void)_fitColumns
{
  NSTableColumn *const flexible = [_table tableColumnWithIdentifier:_configuration.flexibleColumn];
  if (!flexible) {
    return;
  }
  const CGFloat visibleWidth = _scrollView.contentView.bounds.size.width;
  CGFloat othersWidth = 0;
  for (NSTableColumn *column in _table.tableColumns) {
    othersWidth += (column == flexible ? 0 : column.width) + _table.intercellSpacing.width;
  }
  _fitting = YES;
  flexible.width = std::max(flexible.minWidth, std::floor(visibleWidth - othersWidth));
  _fitting = NO;
  _fittedWidth = visibleWidth;
}

- (void)_columnDidResize:(NSNotification *)notification
{
  // Resizing any other column gives or takes the difference from the flexible one.
  NSTableColumn *const resized = DESafeCastToClass(notification.userInfo[@"NSTableColumn"], NSTableColumn);
  if (resized && !_fitting && ![resized.identifier isEqualToString:_configuration.flexibleColumn]) {
    [self _fitColumns];
  }
  if (_wrappingColumn && [resized.identifier isEqualToString:_wrappingColumn]) {
    // While the HUD or a column divider is dragged, only the rows in view are measured again; the rest follow when
    // the drag ends: the view's live resize ends with viewDidEndLiveResize, and a delayed perform runs in the default
    // run loop mode, after a column drag's tracking loop.
    const BOOL draggingColumn = _table.headerView.resizedColumn >= 0;
    if (_contentView.inLiveResize || draggingColumn) {
      [_table noteHeightOfRowsWithIndexesChanged:[NSIndexSet
                                                   indexSetWithIndexesInRange:[_table rowsInRect:_table.visibleRect]]];
    } else {
      [self _measureAllRows];
    }
    if (draggingColumn) {
      [NSObject cancelPreviousPerformRequestsWithTarget:self selector:@selector(_measureAllRows) object:nil];
      [self performSelector:@selector(_measureAllRows) withObject:nil afterDelay:0];
    }
  }
  _contentView.needsLayout = YES;
}

- (void)_measureAllRows
{
  if (_wrappingColumn) {
    [_table
      noteHeightOfRowsWithIndexesChanged:[NSIndexSet indexSetWithIndexesInRange:NSMakeRange(0, _shownRows.count)]];
  }
}

- (void)_tableDidScroll:(NSNotification *)notification
{
  // Only horizontal scrolling moves the controls over their columns.
  const CGFloat x = _scrollView.contentView.bounds.origin.x;
  if (x != _scrolledX) {
    _scrolledX = x;
    _contentView.needsLayout = YES;
  }
}

#pragma mark - Rows

- (void)appendRows:(NSArray<DEHUDTableRow *> *)rows
{
  if (rows.count == 0) {
    return;
  }
  // Only the newest rows of a batch longer than the table fit, so the rows trimmed below are all ones already shown.
  if (rows.count > kDEHUDTableMaximumRows) {
    rows = [rows subarrayWithRange:NSMakeRange(rows.count - kDEHUDTableMaximumRows, kDEHUDTableMaximumRows)];
  }
  [_rows addObjectsFromArray:rows];
  NSArray<DEHUDTableRow *> *trimmed = @[];
  if (_rows.count > kDEHUDTableMaximumRows + kDEHUDTableTrimBatch) {
    const NSRange oldest = NSMakeRange(0, _rows.count - kDEHUDTableMaximumRows);
    trimmed = [_rows subarrayWithRange:oldest];
    [_rows removeObjectsInRange:oldest];
  }
  if ([self _addItemsOfRows:rows]) {
    [self _rebuildChecklist];
  }
  if (!_table) {
    return;
  }
  // Trimmed rows leave and new rows go where they sort, so the rows already shown aren't sorted or drawn again.
  const BOOL atBottom = [self _isScrolledToBottom];
  [_table beginUpdates];
  if (trimmed.count > 0) {
    NSSet<DEHUDTableRow *> *const trimmedRows = [NSSet setWithArray:trimmed];
    NSIndexSet *const gone =
      [_shownRows indexesOfObjectsPassingTest:^BOOL(DEHUDTableRow *row, NSUInteger index, BOOL *stop) {
        return [trimmedRows containsObject:row];
      }];
    [_shownRows removeObjectsAtIndexes:gone];
    [_table removeRowsAtIndexes:gone withAnimation:NSTableViewAnimationEffectNone];
  }
  NSArray<DEHUDTableRow *> *const added = [self _rowsShownOf:rows];
  if ([self _isInArrivalOrder]) {
    if (added.count > 0) {
      const NSUInteger start = _shownRows.count;
      [_shownRows addObjectsFromArray:added];
      [_table insertRowsAtIndexes:[NSIndexSet indexSetWithIndexesInRange:NSMakeRange(start, added.count)]
                    withAnimation:NSTableViewAnimationEffectNone];
    }
  } else {
    const NSComparator order = _comparatorOfSortDescriptors(_table.sortDescriptors);
    for (DEHUDTableRow *row in added) {
      const NSUInteger index = [_shownRows indexOfObject:row
                                           inSortedRange:NSMakeRange(0, _shownRows.count)
                                                 options:NSBinarySearchingInsertionIndex | NSBinarySearchingLastEqual
                                         usingComparator:order];
      [_shownRows insertObject:row atIndex:index];
      [_table insertRowsAtIndexes:[NSIndexSet indexSetWithIndex:index] withAnimation:NSTableViewAnimationEffectNone];
    }
  }
  [_table endUpdates];
  [self _followNewRowsIfAtBottom:atBottom];
  _emptyLabel.hidden = _rows.count > 0;
}

- (void)replaceRows:(NSArray<DEHUDTableRow *> *)rows
{
  [_rows setArray:rows];
  [_itemKeys removeAllObjects];
  [_itemNames removeAllObjects];
  [self _addItemsOfRows:rows];
  [self _rebuildChecklist];
  [self _rearrangeRows];
}

- (void)reloadRows:(NSArray<DEHUDTableRow *> *)rows
{
  NSMutableIndexSet *const indexes = [NSMutableIndexSet indexSet];
  for (DEHUDTableRow *row in rows) {
    const NSUInteger index = [_shownRows indexOfObjectIdenticalTo:row];
    if (index != NSNotFound) {
      [indexes addIndex:index];
    }
  }
  [_table reloadDataForRowIndexes:indexes
                    columnIndexes:[NSIndexSet indexSetWithIndexesInRange:NSMakeRange(0, _table.numberOfColumns)]];
}

- (void)tableKeyDown:(NSEvent *)event
{
  [_table keyDown:event];
}

/// Adds the checklist items of rows not seen before; whether there were any.
- (BOOL)_addItemsOfRows:(NSArray<DEHUDTableRow *> *)rows
{
  const NSUInteger itemCount = _itemKeys.count;
  for (DEHUDTableRow *row in rows) {
    if (row.itemKey.length == 0) {
      continue;
    }
    if (!_itemNames[row.itemKey]) {
      [_itemKeys addObject:row.itemKey];
    }
    _itemNames[row.itemKey] = row.itemName;
  }
  return _itemKeys.count != itemCount;
}

- (BOOL)_isInArrivalOrder
{
  NSSortDescriptor *const sort = _table.sortDescriptors.firstObject;
  return !sort || ([sort.key isEqualToString:@"sequence"] && sort.ascending);
}

- (BOOL)_isScrolledToBottom
{
  return NSMaxY(_scrollView.contentView.bounds) >= NSHeight(_table.bounds) - 2 * _table.rowHeight;
}

- (void)_followNewRowsIfAtBottom:(BOOL)atBottom
{
  if (_showsClock && atBottom && _table.selectedRowIndexes.count == 0 && [self _isInArrivalOrder] &&
      _shownRows.count > 0) {
    [_table scrollRowToVisible:static_cast<NSInteger>(_shownRows.count) - 1];
  }
}

/// The rows that pass the checklist and the filter, in their order.
- (NSArray<DEHUDTableRow *> *)_rowsShownOf:(NSArray<DEHUDTableRow *> *)rows
{
  NSString *const filter = _searchField.stringValue ?: @"";
  if (filter.length == 0 && _hiddenKeys.count == 0) {
    return rows;
  }
  NSSet<NSString *> *const hiddenKeys = _hiddenKeys;
  return [rows filter:^BOOL(DEHUDTableRow *row) {
    if (row.system) {
      return filter.length == 0;
    }
    if (row.itemKey.length > 0 && [hiddenKeys containsObject:row.itemKey]) {
      return NO;
    }
    if (filter.length == 0) {
      return YES;
    }
    for (NSString *text in row.cells.objectEnumerator) {
      if ([text rangeOfString:filter options:NSCaseInsensitiveSearch].location != NSNotFound) {
        return YES;
      }
    }
    return NO;
  }];
}

/// Filters and sorts every row again, keeping rows with the same sequence selected.
- (void)_rearrangeRows
{
  if (!_table) {
    return;
  }
  NSMutableSet<NSNumber *> *const selected = [NSMutableSet set];
  [_table.selectedRowIndexes enumerateIndexesUsingBlock:^(NSUInteger index, BOOL *stop) {
    if (index < self->_shownRows.count) {
      [selected addObject:@(self->_shownRows[index].sequence)];
    }
  }];
  const BOOL atBottom = [self _isScrolledToBottom];
  NSArray<DEHUDTableRow *> *rows = [self _rowsShownOf:_rows];
  if (![self _isInArrivalOrder]) {
    rows = [rows sortedArrayUsingDescriptors:_table.sortDescriptors];
  }
  [_shownRows setArray:rows];
  [_table reloadData];
  [_table selectRowIndexes:[_shownRows
                             indexesOfObjectsPassingTest:^BOOL(DEHUDTableRow *row, NSUInteger index, BOOL *stop) {
                               return [selected containsObject:@(row.sequence)];
                             }]
      byExtendingSelection:NO];
  [self _followNewRowsIfAtBottom:atBottom && selected.count == 0];
  _emptyLabel.hidden = _rows.count > 0;
}

#pragma mark - Checklist

- (void)_rebuildChecklist
{
  NSMenu *const menu = _checklistButton.menu;
  if (!menu) {
    return;
  }
  [menu removeAllItems];
  NSSet<NSString *> *const hiddenKeys = _hiddenKeys;
  const NSUInteger shown = [_itemKeys filter:^BOOL(NSString *key) {
                             return ![hiddenKeys containsObject:key];
                           }].count;
  NSString *const noun = _configuration.itemNoun;
  // A pull-down's first item is its title.
  [menu
    addItemWithTitle:shown == _itemKeys.count
      ? [NSString stringWithFormat:NSLocalizedString(@"All %@", @"HUD table checklist title, every item shown"), noun]
      : shown == 0
      ? [NSString stringWithFormat:NSLocalizedString(@"No %@", @"HUD table checklist title, every item hidden"), noun]
      : [NSString stringWithFormat:NSLocalizedString(@"%lu of %lu %@", @"HUD table checklist title, some items shown"),
                                   static_cast<unsigned long>(shown),
                                   static_cast<unsigned long>(_itemKeys.count),
                                   noun]
              action:nil
       keyEquivalent:@""];
  if (_itemKeys.count == 0) {
    [menu addItemWithTitle:_configuration.emptyChecklistText action:nil keyEquivalent:@""].enabled = NO;
    return;
  }
  [menu addItemWithTitle:NSLocalizedString(@"Show All", @"HUD table checklist item that shows every item's rows")
                  action:@selector(_showAllItems:)
           keyEquivalent:@""]
    .target = self;
  [menu addItemWithTitle:NSLocalizedString(@"Hide All", @"HUD table checklist item that hides every item's rows")
                  action:@selector(_hideAllItems:)
           keyEquivalent:@""]
    .target = self;
  [menu addItem:NSMenuItem.separatorItem];
  for (NSString *key in _itemKeys) {
    // A checkbox in the menu keeps it open while items are shown and hidden.
    NSButton *const checkbox = [NSButton checkboxWithTitle:_itemNames[key] ?: @""
                                                    target:self
                                                    action:@selector(_toggleItem:)];
    checkbox.identifier = key;
    checkbox.state = [_hiddenKeys containsObject:key] ? NSControlStateValueOff : NSControlStateValueOn;
    checkbox.toolTip = NSLocalizedString(@"Show or hide its rows. Option-click to show only this one.",
                                         @"HUD table checklist item tooltip");
    const CGSize size = checkbox.fittingSize;
    NSView *const itemView = [[NSView alloc] initWithFrame:CGRectMake(0, 0, size.width + 28, size.height + 4)];
    checkbox.frame = CGRectMake(14, 2, size.width, size.height);
    [itemView addSubview:checkbox];
    NSMenuItem *const item = [NSMenuItem new];
    item.view = itemView;
    [menu addItem:item];
  }
}

- (void)_toggleItem:(NSButton *)checkbox
{
  NSString *const key = checkbox.identifier;
  if (!key) {
    return;
  }
  if (NSApp.currentEvent.modifierFlags & NSEventModifierFlagOption) {
    [_hiddenKeys addObjectsFromArray:_itemKeys];
    [_hiddenKeys removeObject:key];
  } else if (checkbox.state == NSControlStateValueOn) {
    [_hiddenKeys removeObject:key];
  } else {
    [_hiddenKeys addObject:key];
  }
  [self _checklistDidChange];
}

- (void)_showAllItems:(NSMenuItem *)sender
{
  [_hiddenKeys removeAllObjects];
  [self _checklistDidChange];
}

- (void)_hideAllItems:(NSMenuItem *)sender
{
  [_hiddenKeys addObjectsFromArray:_itemKeys];
  [self _checklistDidChange];
}

- (void)_checklistDidChange
{
  [self _rebuildChecklist];
  [self _rearrangeRows];
}

#pragma mark - Clock menu

- (void)_rebuildClockMenu
{
  NSMenu *const menu = _clockButton.menu;
  [menu removeAllItems];
  // A pull-down's first item is its title.
  [menu addItemWithTitle:_clockTitle(_showsFrames) action:nil keyEquivalent:@""];
  for (NSNumber *frames in @[ @NO, @YES ]) {
    NSMenuItem *const item = [menu addItemWithTitle:_clockTitle(frames.boolValue)
                                             action:@selector(_chooseClock:)
                                      keyEquivalent:@""];
    item.target = self;
    item.tag = frames.boolValue;
    item.state = frames.boolValue == _showsFrames ? NSControlStateValueOn : NSControlStateValueOff;
  }
}

- (void)_chooseClock:(NSMenuItem *)item
{
  _showsFrames = item.tag != 0;
  [_table tableColumnWithIdentifier:DEHUDTableClockColumn].title = _clockTitle(_showsFrames);
  [self _rebuildClockMenu];
  [_table reloadData];
}

#pragma mark - Actions

- (void)_clear:(NSButton *)sender
{
  [_rows removeAllObjects];
  [_itemKeys removeAllObjects];
  [_itemNames removeAllObjects];
  [self _rebuildChecklist];
  [self _rearrangeRows];
  if (_onClear) {
    _onClear();
  }
}

- (void)_toggleCheckbox:(NSButton *)checkbox
{
  DEHUDTableRow *const row = [self _rowAtIndex:[_table rowForView:checkbox]];
  if (row && checkbox.identifier) {
    DESafeCallBlock(_onToggleCheck, row, checkbox.identifier, checkbox.state == NSControlStateValueOn);
  }
}

- (nullable DEHUDTableRow *)_rowAtIndex:(NSInteger)index
{
  return index >= 0 && index < static_cast<NSInteger>(_shownRows.count) ? _shownRows[static_cast<NSUInteger>(index)]
                                                                        : nil;
}

- (NSArray<DEHUDTableRow *> *)_selectedRows
{
  return
    [_shownRows objectsAtIndexes:[_table.selectedRowIndexes indexesPassingTest:^BOOL(NSUInteger index, BOOL *stop) {
                  return index < self->_shownRows.count;
                }]];
}

- (void)_doubleClickRow:(NSTableView *)sender
{
  DEHUDTableRow *const row = [self _rowAtIndex:sender.clickedRow];
  NSUserInterfaceItemIdentifier const column =
    sender.clickedColumn >= 0 ? sender.tableColumns[static_cast<NSUInteger>(sender.clickedColumn)].identifier : @"";
  if (DEPatchIndexPathModel *const target = row.columnPaths[column] ?: row.patchPath) {
    DESafeCallBlock(_onActivatePatch, target);
  }
}

- (NSString *)_textOfRow:(DEHUDTableRow *)row column:(NSUserInterfaceItemIdentifier)identifier
{
  if ([identifier isEqualToString:DEHUDTableClockColumn]) {
    if (row.frame <= 0) {
      return @"";
    }
    return _showsFrames ? [NSString stringWithFormat:@"%lld", row.frame]
                        : [NSString stringWithFormat:@"%.3f", row.time];
  }
  return row.cells[identifier] ?: @"";
}

- (void)copy:(nullable id)sender
{
  NSArray<DEHUDTableRow *> *const rows = [self _selectedRows];
  if (rows.count == 0) {
    return;
  }
  NSArray<NSTableColumn *> *const columns = [_table.tableColumns filter:^BOOL(NSTableColumn *column) {
    const DEHUDTableColumnStyle style = self->_columnsByIdentifier[column.identifier].style;
    return style != DEHUDTableColumnStyleImage && style != DEHUDTableColumnStyleCheckbox;
  }];
  NSMutableArray<NSString *> *const lines = [NSMutableArray arrayWithObject:[[columns map:^id(NSTableColumn *column) {
                                                              return column.title;
                                                            }] componentsJoinedByString:@"\t"]];
  for (DEHUDTableRow *row in rows) {
    [lines addObject:[[columns map:^id(NSTableColumn *column) {
             return [self _textOfRow:row column:column.identifier];
           }] componentsJoinedByString:@"\t"]];
  }
  NSPasteboard *const pasteboard = NSPasteboard.generalPasteboard;
  [pasteboard clearContents];
  [pasteboard setString:[lines componentsJoinedByString:@"\n"] forType:NSPasteboardTypeString];
}

#pragma mark - NSSearchFieldDelegate

- (void)controlTextDidChange:(NSNotification *)notification
{
  [self _rearrangeRows];
}

#pragma mark - NSTableViewDataSource

- (NSInteger)numberOfRowsInTableView:(NSTableView *)tableView
{
  return static_cast<NSInteger>(_shownRows.count);
}

- (void)tableView:(NSTableView *)tableView sortDescriptorsDidChange:(NSArray<NSSortDescriptor *> *)oldDescriptors
{
  [self _rearrangeRows];
}

- (nullable id<NSPasteboardWriting>)tableView:(NSTableView *)tableView pasteboardWriterForRow:(NSInteger)rowIndex
{
  return [self _rowAtIndex:rowIndex].pasteboardWriter;
}

- (void)tableView:(NSTableView *)tableView
   draggingSession:(NSDraggingSession *)session
  willBeginAtPoint:(NSPoint)screenPoint
     forRowIndexes:(NSIndexSet *)rowIndexes
{
  DESafeCallBlock(_onDragRows, [_shownRows objectsAtIndexes:rowIndexes], session.draggingPasteboard);
}

#pragma mark - NSTableViewDelegate

- (void)tableViewSelectionDidChange:(NSNotification *)notification
{
  DESafeCallBlock(_onSelectRows, [self _selectedRows]);
}

- (void)tableView:(NSTableView *)tableView didAddRowView:(NSTableRowView *)rowView forRow:(NSInteger)rowIndex
{
  DEHUDTableRow *const row = [self _rowAtIndex:rowIndex];
  if (!row) {
    return;
  }
  [_rowsOnScreen setObject:row forKey:rowView];
  DESafeCallBlock(_onShowRow, row);
}

- (void)tableView:(NSTableView *)tableView didRemoveRowView:(NSTableRowView *)rowView forRow:(NSInteger)rowIndex
{
  // A removed row's index is -1, so the row comes from the row view.
  DEHUDTableRow *const row = [_rowsOnScreen objectForKey:rowView];
  if (!row) {
    return;
  }
  [_rowsOnScreen removeObjectForKey:rowView];
  DESafeCallBlock(_onHideRow, row);
}

/// The font of a row's text in a Value column.
static NSFont *_valueFont(DEHUDTableRow *row)
{
  return row.system ? [NSFont systemFontOfSize:kDEHUDTableFontSize]
                    : [NSFont monospacedSystemFontOfSize:kDEHUDTableFontSize weight:NSFontWeightRegular];
}

/// Tall enough for the row's wrapped text in the Value column, measured once per column width.
- (CGFloat)tableView:(NSTableView *)tableView heightOfRow:(NSInteger)rowIndex
{
  DEHUDTableRow *const row = [self _rowAtIndex:rowIndex];
  NSTableColumn *const column = _wrappingColumn ? [tableView tableColumnWithIdentifier:_wrappingColumn] : nil;
  if (!row || !column) {
    return tableView.rowHeight;
  }
  // A label insets its text by a couple of points on each side.
  const CGFloat width = column.width - 4;
  if (width != _measuredWidth) {
    [_rowHeights removeAllObjects];
    _measuredWidth = width;
  }
  if (NSNumber *const cached = [_rowHeights objectForKey:row]) {
    return cached.doubleValue;
  }
  NSFont *const font = _valueFont(row);
  const CGRect bounds = [[self _textOfRow:row column:_wrappingColumn]
    boundingRectWithSize:NSMakeSize(std::max<CGFloat>(1, width), CGFLOAT_MAX)
                 options:NSStringDrawingUsesLineFragmentOrigin
              attributes:@{NSFontAttributeName : font}];
  const CGFloat lineHeight = std::ceil(font.ascender - font.descender + font.leading);
  const CGFloat height =
    std::max(tableView.rowHeight, std::min(std::ceil(bounds.size.height), kDEHUDTableMaximumLines * lineHeight) + 4);
  [_rowHeights setObject:@(height) forKey:row];
  return height;
}

- (nullable NSView *)tableView:(NSTableView *)tableView
            viewForTableColumn:(nullable NSTableColumn *)tableColumn
                           row:(NSInteger)rowIndex
{
  DEHUDTableRow *const row = [self _rowAtIndex:rowIndex];
  if (!tableColumn || !row) {
    return nil;
  }
  NSUserInterfaceItemIdentifier const identifier = tableColumn.identifier;
  const BOOL clock = [identifier isEqualToString:DEHUDTableClockColumn];
  const DEHUDTableColumnStyle style = clock ? DEHUDTableColumnStyleMetric : _columnsByIdentifier[identifier].style;
  NSTableCellView *cellView =
    DESafeCastToClass([tableView makeViewWithIdentifier:identifier owner:self], NSTableCellView);
  if (!cellView) {
    cellView = [self _makeCellViewWithIdentifier:identifier style:style];
  }
  NSString *toolTip = row.toolTips[identifier];
  if (!toolTip && (row.columnPaths[identifier] || (style == DEHUDTableColumnStyleName && row.patchPath))) {
    toolTip = NSLocalizedString(@"Double-click to show it", @"HUD table tooltip of a cell that shows a patch");
  }
  if (!toolTip && clock && row.frame > 0) {
    toolTip = _showsFrames
      ? [NSString
          stringWithFormat:NSLocalizedString(@"%.3f s", @"HUD table tooltip, a row's time in seconds"), row.time]
      : [NSString
          stringWithFormat:NSLocalizedString(@"Frame %lld", @"HUD table tooltip, a row's frame number"), row.frame];
  }
  cellView.toolTip = toolTip;
  if (style == DEHUDTableColumnStyleImage || style == DEHUDTableColumnStyleCheckbox) {
    NSNumber *const check = style == DEHUDTableColumnStyleCheckbox ? row.checks[identifier] : nil;
    NSButton *const checkbox = DESafeCastToClass(cellView.subviews.lastObject, NSButton);
    checkbox.hidden = check == nil;
    checkbox.state = check.boolValue ? NSControlStateValueOn : NSControlStateValueOff;
    cellView.imageView.hidden = check != nil;
    cellView.imageView.image = row.image;
    return cellView;
  }
  NSTextField *const cell = cellView.textField;
  cell.stringValue = [self _textOfRow:row column:identifier];
  switch (style) {
    case DEHUDTableColumnStyleMetric:
      cell.textColor = NSColor.tertiaryLabelColor;
      break;
    case DEHUDTableColumnStyleName:
      cell.textColor = NSColor.secondaryLabelColor;
      break;
    case DEHUDTableColumnStyleValue:
      cell.font = _valueFont(row);
      cell.textColor = row.system ? NSColor.secondaryLabelColor
        : row.error               ? NSColor.systemRedColor
        : row.warning             ? NSColor.systemOrangeColor
                                  : NSColor.labelColor;
      break;
    case DEHUDTableColumnStyleText:
    case DEHUDTableColumnStyleImage:
    case DEHUDTableColumnStyleCheckbox:
    default:
      cell.textColor = row.system ? NSColor.secondaryLabelColor : NSColor.labelColor;
      break;
  }
  return cellView;
}

/// A cell view for a column: a label styled for the column, or an image with a checkbox over it.
- (NSTableCellView *)_makeCellViewWithIdentifier:(NSUserInterfaceItemIdentifier)identifier
                                           style:(DEHUDTableColumnStyle)style
{
  NSTableCellView *const cellView = [NSTableCellView new];
  cellView.identifier = identifier;
  NSMutableArray<NSView *> *const contents = [NSMutableArray array];
  if (style == DEHUDTableColumnStyleImage || style == DEHUDTableColumnStyleCheckbox) {
    NSImageView *const imageView = [NSImageView new];
    imageView.imageScaling = NSImageScaleProportionallyDown;
    cellView.imageView = imageView;
    [contents addObject:imageView];
  } else {
    NSTextField *const label = [NSTextField labelWithString:@""];
    label.font = style == DEHUDTableColumnStyleMetric
      ? [NSFont monospacedDigitSystemFontOfSize:kDEHUDTableFontSize weight:NSFontWeightRegular]
      : [NSFont systemFontOfSize:kDEHUDTableFontSize];
    label.alignment = style == DEHUDTableColumnStyleMetric ? NSTextAlignmentRight : NSTextAlignmentNatural;
    label.maximumNumberOfLines = style == DEHUDTableColumnStyleValue ? 0 : 1;
    label.lineBreakMode = style == DEHUDTableColumnStyleValue ? NSLineBreakByWordWrapping : NSLineBreakByTruncatingTail;
    cellView.textField = label;
    [contents addObject:label];
  }
  if (style == DEHUDTableColumnStyleCheckbox) {
    NSButton *const checkbox = [NSButton checkboxWithTitle:@"" target:self action:@selector(_toggleCheckbox:)];
    checkbox.identifier = identifier;
    checkbox.imagePosition = NSImageOnly;
    [contents addObject:checkbox];
  }
  for (NSView *content in contents) {
    // A label starts at its text's size; it has to start at the cell's size to grow with it.
    content.frame = cellView.bounds;
    content.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;
    [cellView addSubview:content];
  }
  return cellView;
}

@end

NS_ASSUME_NONNULL_END
