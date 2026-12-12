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

#import "DEEnumEditorView.h"

#import <DEReportObjC/DEReportObjC.h>
#import <OrigamiStyles/NSColor+DEColors.h>
#import <Utils/CGGeometry+DAdditions.h>
#import <Utils/NSArray+DAdditions.h>
#import <Utils/NSString+DUniqueString.h>
#import <ViewUtils/DESimpleRowView.h>
#import <ViewUtils/NSView+BackingScaleFactor.h>

#pragma mark - Constants

static NSString *const kDEEnumEditorRowViewIdentifier = @"kDEEnumEditorRowViewIdentifier";
static NSString *const kDEEnumEditorRowIdentifier = @"kDEEnumEditorRowIdentifier";
static NSString *const kDEEnumEditorRowDragType = @"kDEEnumEditorRowDragType";
static NSString *const kDefaultColumnIdentifier = @"DefaultColumnIdentifier";
static const CGFloat kDEEnumEditorBottomToolbarViewHeight = 28.f;
static const CGFloat kDEEnumEditorBottomToolbarTopMargin = 8.f;
static const CGFloat kDEEnumEditorRowHeight = 24.f;
static const CGFloat kDEEnumEditorRowSpacing = 2.f;
static const CGFloat kDEEnumEditorBorderPadding = 4.f;

#pragma mark - Item Wrapper

// We wrap strings into an item with an identifier so the table view doesn't get
// confused with duplicate string values
@interface DEEnumItem : NSObject
+ (instancetype)withEnumOption:(NSString *)option;
- (instancetype)renamed:(NSString *)option;
@property (class, nonatomic, readonly) NSString *defaultOptionName;
@property (nonatomic, readonly, strong) NSString *title;
@property (nonatomic, readonly, strong) NSString *identifier;
@end

@implementation DEEnumItem

+ (NSString *)defaultOptionName
{
  return NSLocalizedString(@"New Option", @"Title for default option");
}

- (instancetype)init
{
  self = [super init];
  if (!self) {
    return nil;
  }

  _title = DEEnumItem.defaultOptionName;
  _identifier = [[NSUUID UUID] UUIDString];

  return self;
}

+ (instancetype)withEnumOption:(NSString *)option
{
  DEEnumItem *item = [[self alloc] init];
  if (!item) {
    return nil;
  }
  item->_title = option;
  return item;
}

- (instancetype)renamed:(NSString *)option
{
  DEEnumItem *renamed = [self.class withEnumOption:option];
  // Keep our identifier the same
  renamed->_identifier = _identifier;
  return renamed;
}

- (BOOL)isEqual:(id)object
{
  return [object isKindOfClass:self.class] && [((DEEnumItem *)object)->_identifier isEqualToString:_identifier];
}

@end

#pragma mark - DEEnumScrollView

@interface DEEnumScrollView : NSScrollView
@end
@implementation DEEnumScrollView
// Overriding this allows the scroll event to bubble up to our parent scrollview
// We don't actually scroll - we just resize!
- (void)scrollWheel:(NSEvent *)event
{
  [self.nextResponder scrollWheel:event];
}

@end

#pragma mark - DEEnumEditorView

@interface DEEnumEditorView () <DEOutlineViewDelegate, NSOutlineViewDataSource, CALayerDelegate>
@property (nullable, nonatomic, readonly, strong) DESimpleRowView *selectedSimpleRowView;
@end

@implementation DEEnumEditorView {
  DEOutlineView *_tableView;
  NSScrollView *_outerScrollView;
  CALayer *_borderView;
  CGFloat _calculatedHeight;

  NSButton *_addButton;
  NSMutableArray<DEEnumItem *> *_enumItems;

  __weak id<DEEnumEditorViewDelegate> _delegate;
}

+ (id<CAAction>)actionForLayer:(CALayer *)layer forKey:(NSString *)event
{
  return nil;
}

NS_INLINE CGFloat sizeForNumberOfItems(NSUInteger count)
{
  return (kDEEnumEditorBorderPadding * 2) + ((kDEEnumEditorRowHeight + kDEEnumEditorRowSpacing) * count) +
    kDEEnumEditorBottomToolbarViewHeight + (kDEEnumEditorBottomToolbarTopMargin * 2);
}

- (instancetype)initWithOptions:(NSArray<NSString *> *)options delegate:(id<DEEnumEditorViewDelegate>)delegate
{
  const BOOL defaultedOptions = options.count == 0;
  if (defaultedOptions) {
    options = @[ @"Option" ];
  }

  self = [super initWithFrame:{.size = {.height = sizeForNumberOfItems(options.count)}}];
  if (!self) {
    return nil;
  }

  // Build up our initial array of items
  _enumItems = [[options map:^id(NSString *obj) {
    return [DEEnumItem withEnumOption:obj];
  }] mutableCopy];

  _delegate = delegate;
  _calculatedHeight = sizeForNumberOfItems(options.count);

  _tableView = [[DEOutlineView alloc] initWithFrame:self.bounds];
  _tableView.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;
  _tableView.indentationPerLevel = 0.0;
  _tableView.dataSource = self;
  _tableView.delegate = self;
  _tableView.headerView = nil;
  _tableView.backgroundColor = [NSColor clearColor];
  _tableView.allowsMultipleSelection = NO;
  _tableView.autoresizesOutlineColumn = false;
  _tableView.doubleAction = @selector(doubleClicked:);
  _tableView.draggingDestinationFeedbackStyle = NSTableViewDraggingDestinationFeedbackStyleGap;
  [_tableView registerForDraggedTypes:@[ kDEEnumEditorRowDragType ]];
  _tableView.style = NSTableViewStylePlain;

  NSTableColumn *c = [[NSTableColumn alloc] initWithIdentifier:kDefaultColumnIdentifier];
  c.resizingMask = NSTableColumnAutoresizingMask;
  c.editable = NO;
  [_tableView addTableColumn:c];
  [_tableView setOutlineTableColumn:c];

  _outerScrollView = [[DEEnumScrollView alloc] initWithFrame:self.bounds];
  _outerScrollView.drawsBackground = NO;
  _outerScrollView.documentView = _tableView;
  _outerScrollView.hasHorizontalScroller = YES; // To allow for long items
  _outerScrollView.hasVerticalScroller = NO;
  _outerScrollView.nextResponder = self;

  [self addSubview:_outerScrollView];

  _addButton = [NSButton buttonWithTitle:@"+ Add Option" target:self action:@selector(addOption:)];
  _addButton.font = [NSFont systemFontOfSize:NSFont.smallSystemFontSize weight:NSFontWeightMedium];
  _addButton.bordered = NO;
  [self addSubview:_addButton];

  // Set up our border
  _borderView = [CALayer layer];
  _borderView.cornerRadius = 4;
  _borderView.borderColor = [NSColor deUIBlack25].CGColor;
  _borderView.delegate = self;
  _borderView.backgroundColor = [NSColor clearColor].CGColor;
  [self.layer insertSublayer:_borderView atIndex:0];

  if (defaultedOptions) {
    [self _notifyDelegateOfItemChanges:_enumItems];
  }

  return self;
}

- (BOOL)wantsLayoutOnBackingScaleFactorChange
{
  return YES;
}

#pragma mark - Layout

- (void)layout
{
  [super layout];

  // NOTE: This had an issue with creating invalid frames, so we are aggressively guarding
  // against negative sizes here.

  _borderView.borderWidth = 1.f / self.de_backingScaleFactor;
  _borderView.frame = {
    .size =
      {
        self.bounds.size.width,
        MAX(0,
            self.bounds.size.height - kDEEnumEditorBottomToolbarViewHeight - (kDEEnumEditorBottomToolbarTopMargin * 2)),
      },
  };

  _outerScrollView.frame =
    CGRectInsetSafely(_borderView.bounds, kDEEnumEditorBorderPadding, kDEEnumEditorBorderPadding);

  [_addButton sizeToFit];
  const CGSize currentSize = _addButton.frame.size;
  _addButton.frame = {
    .origin =
      {
        kDEEnumEditorBottomToolbarTopMargin,
        MAX(0,
            self.bounds.size.height - kDEEnumEditorBottomToolbarTopMargin -
              ((kDEEnumEditorBottomToolbarViewHeight / 2) + (currentSize.height / 2))),
      },
    .size = currentSize,
  };
}

- (CGSize)de_sizeThatFits:(CGSize)size
{
  return {size.width, _calculatedHeight};
}

#pragma mark - Item Helpers

- (void)_notifyDelegateOfItemChanges:(NSArray<DEEnumItem *> *)items
{
  NSArray<NSString *> *options = [items map:^id(DEEnumItem *obj) {
    return obj.title;
  }];
  [_delegate enumEditorView:self itemsChanged:options];
}

- (void)_removeItem:(DEEnumItem *)item
{
  [_enumItems removeObject:item];
  [_tableView reloadData];
  [self _notifyDelegateOfItemChanges:_enumItems];
}

#pragma mark - DataSource/Delegate

- (NSTableRowView *)outlineView:(DEOutlineView *)outlineView rowViewForItem:(id)item
{
  // We use a custom row view to handle selection / highlight feedback.
  DEOutlineRowView *rowView = [outlineView makeViewWithIdentifier:kDEEnumEditorRowViewIdentifier owner:self];
  if (!rowView) {
    rowView = [[DEOutlineRowView alloc] initWithFrame:NSZeroRect];
    rowView.identifier = kDEEnumEditorRowViewIdentifier;
  }

  return rowView;
}

- (NSInteger)outlineView:(NSOutlineView *)outlineView numberOfChildrenOfItem:(id)item
{
  if (!item) {
    return _enumItems.count;
  }
  return 0;
}

- (BOOL)outlineView:(NSOutlineView *)outlineView isItemExpandable:(id)item
{
  return NO;
}

- (BOOL)outlineView:(NSOutlineView *)outlineView isGroupItem:(id)item
{
  return NO;
}

- (id)outlineView:(NSOutlineView *)outlineView child:(NSInteger)index ofItem:(id)item
{
  if (!item) {
    return _enumItems[index];
  }
  return nil;
}

- (NSView *)outlineView:(NSOutlineView *)outlineView
     viewForTableColumn:(NSTableColumn *)tableColumn
                   item:(DEEnumItem *)item
{
  DESimpleRowView *rowView = [outlineView makeViewWithIdentifier:kDEEnumEditorRowIdentifier owner:self];
  if (!rowView) {
    rowView = [[DESimpleRowView alloc] initWithFrame:CGRectZero];
    rowView.identifier = kDEEnumEditorRowIdentifier;
  }
  rowView.titleField.stringValue = item.title;

  // Don't allow deleting the last item
  if (_enumItems.count > 1) {
    rowView.actionIcon = [NSImage imageNamed:@"trash"];
    auto __weak weakSelf = self;
    [rowView setAction:^(DESimpleRowView *r) {
      [weakSelf _removeItem:item];
    }];
  }
  return rowView;
}

- (CGFloat)outlineView:(NSOutlineView *)outlineView heightOfRowByItem:(id)item
{
  return kDEEnumEditorRowHeight;
}

#pragma mark - Drag/Drop

- (void)outlineView:(DEOutlineView *)outlineView
    draggingSession:(NSDraggingSession *)session
   willBeginAtPoint:(NSPoint)screenPoint
           forItems:(NSArray<id> *)draggedItems
{
  // Start drag and group as a list.
  session.draggingFormation = NSDraggingFormationList;

  NSMutableIndexSet *draggedIndices = [NSMutableIndexSet indexSet];
  [draggedItems enumerateObjectsUsingBlock:^(id item, NSUInteger idx, BOOL *stop) {
    [draggedIndices addIndex:[outlineView rowForItem:item]];
  }];
  [outlineView selectRowIndexes:draggedIndices byExtendingSelection:NO];
}

- (BOOL)outlineView:(DEOutlineView *)outlineView
         writeItems:(NSArray<DEEnumItem *> *)items
       toPasteboard:(NSPasteboard *)pasteboard
{
  [pasteboard addTypes:@[ kDEEnumEditorRowDragType ] owner:self];
  NSMutableIndexSet *draggedIndices = [NSMutableIndexSet indexSet];
  [items enumerateObjectsUsingBlock:^(id item, NSUInteger idx, BOOL *stop) {
    [draggedIndices addIndex:[outlineView rowForItem:item]];
  }];
  [pasteboard setPropertyList:@{
    @"indexes" : [NSKeyedArchiver archivedDataWithRootObject:[draggedIndices copy] requiringSecureCoding:NO error:nil],
  }
                      forType:kDEEnumEditorRowDragType];
  return YES;
}

- (NSDragOperation)outlineView:(DEOutlineView *)outlineView
                  validateDrop:(id<NSDraggingInfo>)info
                  proposedItem:(id)targetItem
            proposedChildIndex:(NSInteger)childIndex
{
  if (childIndex == NSOutlineViewDropOnItemIndex) {
    return NSDragOperationNone;
  }

  [outlineView clearCachedDragAndDropFeedbackViews];
  return NSDragOperationMove;
}

- (BOOL)outlineView:(DEOutlineView *)outlineView
         acceptDrop:(id<NSDraggingInfo>)info
               item:(DEEnumItem *)targetItem
         childIndex:(NSInteger)childIndex
{
  NSInteger toDrop = childIndex;
  NSIndexSet *const indexSet = [NSKeyedUnarchiver
    unarchivedObjectOfClass:[NSIndexSet class]
                   fromData:[info.draggingPasteboard propertyListForType:kDEEnumEditorRowDragType][@"indexes"]
                      error:nil];
  NSArray<DEEnumItem *> *itemsToMove = [_enumItems objectsAtIndexes:indexSet];
  [_enumItems removeObjectsAtIndexes:indexSet];

  if (toDrop == 0) {
    // Insert at the start
    _enumItems = [[itemsToMove arrayByAddingObjectsFromArray:_enumItems] mutableCopy];
  } else if (toDrop == -1) {
    [_enumItems addObjectsFromArray:itemsToMove];
  } else {
    // Offset our insertion index by the number of items we are moving with index < drop index
    __block NSUInteger offsetCount = 0;
    [indexSet enumerateIndexesUsingBlock:^(NSUInteger idx, BOOL *_Nonnull stop) {
      if (idx < toDrop) {
        offsetCount++;
      }
    }];
    toDrop = MAX(0, toDrop - offsetCount);
    [_enumItems insertObjects:itemsToMove atIndexes:[NSIndexSet indexSetWithIndex:toDrop]];
  }

  // Notify about all the changes we just made
  __block NSInteger movedIndex = toDrop;
  [indexSet enumerateIndexesUsingBlock:^(NSUInteger idx, BOOL *_Nonnull stop) {
    [self->_delegate enumEditorView:self movedOptionFromIndex:idx toIndex:movedIndex];
    movedIndex++;
  }];

  [_tableView reloadData];
  [self _notifyDelegateOfItemChanges:_enumItems];
  return YES;
}

- (void)outlineView:(DEOutlineView *)outlineView
    draggingSession:(NSDraggingSession *)session
       endedAtPoint:(NSPoint)screenPoint
          operation:(NSDragOperation)operation
{
  // Reselect any previously selected rows (in case a drag + drop was cancelled).
  NSIndexSet *selectedIndices = outlineView.selectedRowIndexes;
  [outlineView selectRowIndexes:[NSIndexSet indexSet] byExtendingSelection:NO];
  [outlineView selectRowIndexes:selectedIndices byExtendingSelection:NO];
}

#pragma mark - Events

- (void)doubleClicked:(NSTableView *)sender
{
  DESimpleRowView *contentView = self.selectedSimpleRowView;
  if (contentView) {
    // Edit the title
    if (sender.selectedRow < 0 ||
        sender.selectedRow >= self->_enumItems.count) { // This is -1 when there is no item selected
      return;
    }
    DEEnumItem *selectedItem = self->_enumItems[sender.selectedRow];
    [contentView beginEditingTitleWithEndEditingCallback:^(NSString *value) {
      // Find a unique name
      NSArray<NSString *> *otherNames = [self->_enumItems map:^NSString *(DEEnumItem *obj) {
        if (obj == selectedItem) {
          return nil;
        } else {
          return obj.title;
        }
      }];
      NSString *uniqueName = [NSString uniqueNameForPrefix:value currentNames:otherNames];

      // Replace the old item with the renamed one
      for (int i = 0; i < self->_enumItems.count; i++) {
        DEEnumItem *item = self->_enumItems[i];
        if (item == selectedItem) {
          self->_enumItems[i] = [item renamed:uniqueName];
        }
      }
      [self _notifyDelegateOfItemChanges:self->_enumItems];

      // Notify our cell that we changed this string
      return uniqueName;
    }];
  }
}

- (void)addOption:(NSButton *)sender
{
  // Make sure we are not editing another row or else we crash.
  [self.selectedSimpleRowView endEditing];

  [_enumItems addObject:[DEEnumItem new]];
  [_tableView reloadData];
  [_tableView selectRowIndexes:[NSIndexSet indexSetWithIndex:_enumItems.count - 1] byExtendingSelection:NO];
  [self _notifyDelegateOfItemChanges:_enumItems];

  // We need to dispatch this so the tableview has time to update its internal state
  auto __weak weakSelf = self;
  dispatch_async(dispatch_get_main_queue(), ^{
    // Make the new item editing by default
    if (auto strongSelf = weakSelf) {
      [strongSelf doubleClicked:strongSelf->_tableView];
    }
  });
}

- (DESimpleRowView *)selectedSimpleRowView
{
  if (_tableView.selectedRow == -1) {
    return nil; // Nothing selected.
  }

  DEOutlineRowView *rowView = (DEOutlineRowView *)[_tableView rowViewAtRow:_tableView.selectedRow makeIfNecessary:NO];
  if (!rowView) {
    return nil; // Nothing at selection.
  }

  if (![rowView.rowView isKindOfClass:DESimpleRowView.class]) {
    DEReportMustFix(@"Expected rowView to be a DESimpleRowView instance");
    return nil; // Not a DESimpleRowView
  }

  return (DESimpleRowView *)rowView.rowView;
}

#pragma mark - DYAutoSizableView

- (CGSize)autoSize:(CGSize)availableSize
{
  return {CGFLOAT_MAX, fmin(availableSize.height, sizeForNumberOfItems(_enumItems.count))};
}

- (BOOL)hasFixedSize
{
  return NO;
}

@end
