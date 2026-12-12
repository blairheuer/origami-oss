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

#import "DEComponentDetailsSectionSource.h"

#import <DEReportObjC/DEReportObjC.h>
#import <Model/DEIdentifiable.h>
#import <Model/DEIdentifier.h>
#import <Utils/DESafeAccess.h>
#import <Utils/DSetterDefines.h>
#import <Utils/NSArray+DAdditions.h>
#import <ViewUtils/DEComponentDetailViewController.h>
#import <ViewUtils/DEComponentDetailsRowItem.h>
#import <ViewUtils/DEOutlineView.h>

#import "DEComponentDetailSection.h"

// Drag Drop
static NSString *const kComponentDetailDragPasteboardType = @"kComponentDetailDragPasteboardType";
static NSString *const kComponentDetailItemsPasteboardKey = @"draggedItems";

NS_ASSUME_NONNULL_BEGIN

#pragma mark - DEComponentDetailFlattenedSections

@interface DEComponentDetailsSectionSource () <NSOutlineViewDataSource>

@property (nonatomic, copy) NSArray<DEComponentDetailsRowItem *> *entries;

@end

@implementation DEComponentDetailsSectionSource {
  NSArray<DEComponentDetailsRowItem *> *_topLevelEntries;
}

+ (DEComponentDetailsRowItem *)rowItemForDetailSection:(DEComponentDetailSection *)detailSection
                                         parentSection:(nullable DEComponentDetailSection *)parentSection
                                       flattenChildren:(BOOL)flattenChildren
                                    itemIndexInSection:(NSUInteger)itemIndexInSection
{
  NSMutableArray<DEComponentDetailsRowItem *> *rows = [NSMutableArray new];

  for (NSUInteger i = 0; i < detailSection.numberOfRowsInSection; i++) {
    DEComponentDetailsRowItem *subitem;
    if (auto subsection =
          DESafeCastToClass([detailSection representedObjectForRowAtIndex:i], DEComponentDetailSection)) {
      subitem = [self rowItemForDetailSection:subsection
                                parentSection:detailSection
                              flattenChildren:NO
                           itemIndexInSection:i];
    } else {
      subitem = [[DEComponentDetailsRowItem alloc] initWithIdentifier:DEIdentifierCreate()
                                                              rowType:DEDetailsRowTypeGeneric
                                                      flattenChildren:YES
                                                              section:detailSection
                                                                 item:[detailSection representedObjectForRowAtIndex:i]
                                                   itemIndexInSection:i
                                                                 rows:nil];
    }
    [rows addObject:subitem];
  }

  DEDetailsRowType rowType;
  if (!flattenChildren) {
    rowType = DEDetailsRowTypeExpandableSection;
  } else {
    rowType = DEDetailsRowTypeFlatSection;
  }

  DEComponentDetailsRowItem *item =
    [[DEComponentDetailsRowItem alloc] initWithIdentifier:DEIdentifierCreate()
                                                  rowType:rowType
                                          flattenChildren:flattenChildren
                                                  section:parentSection ? parentSection : detailSection
                                                     item:detailSection
                                       itemIndexInSection:itemIndexInSection
                                                     rows:[rows copy]];
  return item;
}

+ (DEComponentDetailsRowItem *)createSpacerAtEndOfSection:(nullable DEComponentDetailSection *)section
{
  return [[DEComponentDetailsRowItem alloc] initWithIdentifier:DEIdentifierCreate()
                                                       rowType:DEDetailsRowTypeSpacer
                                               flattenChildren:YES
                                                       section:section
                                                          item:nil
                                            itemIndexInSection:section ? section.numberOfRowsInSection : NSNotFound
                                                          rows:nil];
}

- (void)setEntries:(NSArray<DEComponentDetailsRowItem *> *)entries
{
  DSetterReturnIfEqualPointers_DOES_NOT_CHECK_OBJECT_EQUALITY_AND_SHOULD_RARELY_BE_USED(_entries, entries);

  _entries = entries;
  NSMutableArray<DEComponentDetailsRowItem *> *perceivedTopLevelEntries = [NSMutableArray new];

  // Add a spacer at the start to push content down a little more
  DEComponentDetailsRowItem *initialSpacer = [DEComponentDetailsSectionSource createSpacerAtEndOfSection:nil];
  [perceivedTopLevelEntries addObject:initialSpacer];

  for (DEComponentDetailsRowItem *rowItem in _entries) {
    [perceivedTopLevelEntries addObject:rowItem];

    if (_initialSelectedItemIndex == NSNotFound && rowItem.rows.count) {
      _initialSelectedItemIndex = perceivedTopLevelEntries.count;
      _initialSelectedItemIndexInSection = 0;
      _initialSelectedSection = rowItem.section;
    }

    for (DEComponentDetailsRowItem *subItem in rowItem.rows) {
      [perceivedTopLevelEntries addObject:subItem];
    }

    // Add a spacer
    DEComponentDetailsRowItem *spacerEntry =
      [DEComponentDetailsSectionSource createSpacerAtEndOfSection:rowItem.section];
    [perceivedTopLevelEntries addObject:spacerEntry];
  }

  _topLevelEntries = [perceivedTopLevelEntries copy];
}

- (instancetype)initWithSections:(NSArray<DEComponentDetailSection *> *)sections
                     outlineView:(DEOutlineView *)outlineView
                        delegate:(id<DEComponentDetailDataSourceDragDropDelegate>)delegate
{
  self = [super init];
  if (!self) {
    return nil;
  }

  _outlineView = outlineView;
  [_outlineView registerForDraggedTypes:@[ kComponentDetailDragPasteboardType ]];
  _dragDropDelegate = delegate;

  _initialSelectedItemIndex = NSNotFound;
  _initialSelectedItemIndexInSection = NSNotFound;
  NSArray<DEComponentDetailsRowItem *> *sectionRows = [sections map:^id(DEComponentDetailSection *obj) {
    return [DEComponentDetailsSectionSource rowItemForDetailSection:obj
                                                      parentSection:nil
                                                    flattenChildren:YES
                                                 itemIndexInSection:NSNotFound];
  }];

  self.entries = sectionRows;

  return self;
}

- (DEComponentDetailSection *)selectedSection
{
  if (_outlineView.selectedRow == NSNotFound) {
    return self.initialSelectedSection;
  }

  return DESafeCastToClass([_outlineView itemAtRow:_outlineView.selectedRow], DEComponentDetailsRowItem).section;
}

- (id)representedObjectForIndex:(NSUInteger)index
{
  return DESafeCastToClass([_outlineView itemAtRow:index], DEComponentDetailsRowItem).item;
}

- (NSInteger)indexForRepresentedObject:(id)representedObject
{
  for (DEComponentDetailsRowItem *entry in _topLevelEntries) {
    if ([entry.item isEqual:representedObject]) {
      return [_outlineView rowForItem:entry];
    }
    if (!entry.flattenChildren) {
      for (DEComponentDetailsRowItem *subentry in entry.rows) {
        if ([subentry.item isEqual:representedObject]) {
          [_outlineView expandItem:entry];
          return [_outlineView rowForItem:subentry];
        }
      }
    }
  }
  return NSNotFound;
}

- (NSInteger)indexForDetailSectionWithTitle:(NSString *)title section:(DEComponentDetailSection *)section
{
  for (DEComponentDetailsRowItem *entry in _topLevelEntries) {
    if (auto detailSection = DESafeCastToClass(entry.item, DEComponentDetailSection)) {
      if (detailSection.sectionIdentifier == section.sectionIdentifier) {
        if ([detailSection.sectionTitle isEqualToString:title]) {
          return [_outlineView rowForItem:entry];
        }
      }
    }
  }
  return NSNotFound;
}

- (void)matchItem:(id)itemReference
          section:(void (^)(DEComponentDetailSection *_Nonnull, DEDetailsRowType))section
             item:(void (^)(id _Nonnull, DEComponentDetailSection *_Nonnull, NSUInteger))item
           spacer:(nonnull void (^)())spacer
{
  if (auto entry = DESafeCastToClass(itemReference, DEComponentDetailsRowItem)) {
    switch (entry.rowType) {
      case DEDetailsRowTypeSpacer:
        spacer();
        break;
      case DEDetailsRowTypeFlatSection:
      case DEDetailsRowTypeExpandableSection:
        section(entry.item, entry.rowType);
        break;
      case DEDetailsRowTypeGeneric:
        item(entry.item, entry.section, entry.itemIndexInSection);
        break;
      default:
        DE_SWITCH_UNEXPECTED_VALUE_REPORT(DEDetailsRowType, entry.rowType);
        break;
    }
  }
}

- (BOOL)areIndexesSelectable:(NSIndexSet *)indexes
{
  NSMutableArray *items = [NSMutableArray new];
  NSMutableArray<DEComponentDetailsRowItem *> *itemlessRows = [NSMutableArray new];
  [indexes enumerateIndexesUsingBlock:^(NSUInteger idx, BOOL *_Nonnull stop) {
    auto row = DESafeCastToClass([_outlineView itemAtRow:idx], DEComponentDetailsRowItem);
    id item = row.item;
    if (item) {
      [items addObject:item];
    } else {
      [itemlessRows addObject:row];
    }
  }];

  BOOL canBeSelected = NO;
  if (!itemlessRows.count) {
    canBeSelected = [_dragDropDelegate canItemsBeSelected:[items copy]];
  } else if (itemlessRows.count == 1) {
    // This is an exception for the details row because there is no underlying item to represent.
    canBeSelected = !items.count && itemlessRows.firstObject.rowType == DEDetailsRowTypeGeneric;
  }
  if (canBeSelected) {
    [self registerRowWasSelected:indexes.firstIndex];
  }
  return canBeSelected;
}

- (NSArray<id> *)representedObjectsAtIndexes:(NSIndexSet *)indexes
{
  NSMutableArray<id> *objects = [NSMutableArray array];
  [indexes enumerateIndexesUsingBlock:^(NSUInteger idx, BOOL *_Nonnull stop) {
    if (id obj = DESafeCastToClass([_outlineView itemAtRow:idx], DEComponentDetailsRowItem).item) {
      [objects addObject:obj];
    }
  }];
  return [objects copy];
}

- (NSDictionary<NSString *, id> *)dragDropRepresentationOfItem:(DEComponentDetailsRowItem *)itemReference
{
  return @{@"identifier" : @(itemReference.identifier)};
}

- (DEComponentDetailsRowItem *)itemReferenceForDragDropRepresentation:(NSDictionary<NSString *, id> *)representation
{
  NSUInteger dragIdentifier = [representation[@"identifier"] unsignedIntegerValue];
  DEReportMustFixIf(dragIdentifier == DEIdentifierInvalid,
                    @"Got an invalid identifier after dragging an item, this is likely a bug");

  // Don't need a fully fleshed queue or stack because it's only going to go at most one level deeper due to categories.
  for (DEComponentDetailsRowItem *entry in _topLevelEntries) {
    if (entry.identifier == dragIdentifier) {
      return entry;
    }

    if (!entry.flattenChildren) {
      for (DEComponentDetailsRowItem *subentry in entry.rows) {
        if (subentry.identifier == dragIdentifier) {
          return subentry;
        }
      }
    }
  }
  return nil;
}

#pragma mark - NSOutlineViewDataSource

- (NSInteger)outlineView:(NSOutlineView *)outlineView numberOfChildrenOfItem:(nullable DEComponentDetailsRowItem *)item
{
  if (!item) {
    return _topLevelEntries.count;
  } else if (item.flattenChildren) {
    return 0;
  } else {
    return item.rows.count;
  }
}

- (BOOL)outlineView:(NSOutlineView *)outlineView isItemExpandable:(DEComponentDetailsRowItem *)item
{
  if (!item) {
    return NO;
  } else {
    return item.flattenChildren || item.rows.count == 0 ? NO : YES;
  }
}

- (BOOL)outlineView:(NSOutlineView *)outlineView isGroupItem:(id)item
{
  return NO;
}

- (DEComponentDetailsRowItem *)outlineView:(NSOutlineView *)outlineView
                                     child:(NSInteger)index
                                    ofItem:(nullable DEComponentDetailsRowItem *)item
{
  if (item) {
    return item.rows[index];
  } else {
    return _topLevelEntries[index];
  }
}

- (void)replaceSectionsWithSameSectionIdentifiers:(NSArray<DEComponentDetailSection *> *)sections
{
  DEComponentDetailsRowItem *selectedItem = [_outlineView itemAtRow:_outlineView.selectedRow];

  // If items are expanded in this list, maintain that expansion after reload
  NSMutableDictionary<NSString *, NSString *> *expandedSectionIds = [NSMutableDictionary new];

  // On rename of a category, the same amount of expandable sections will exist,
  // but the section ID will change. Handle that accordingly.
  NSMutableSet<NSNumber *> *expandedIndices = [NSMutableSet new];
  NSUInteger topEntryCount = _topLevelEntries.count;

  for (NSUInteger i = 0; i < _topLevelEntries.count; ++i) {
    DEComponentDetailsRowItem *entry = _topLevelEntries[i];
    if (auto section = DESafeCastToClass(entry.item, DEComponentDetailSection)) {
      if ([_outlineView isItemExpanded:entry]) {
        [expandedIndices addObject:@(i)];
        [expandedSectionIds setObject:section.sectionIdentifier forKey:entry.section.sectionTitle];
      }
    }
  }

  _initialSelectedItemIndex = NSNotFound;
  self.entries = [_entries map:^id(DEComponentDetailsRowItem *obj) {
    for (DEComponentDetailSection *section in sections) {
      if (auto detailSection = DESafeCastToClass(obj.item, DEComponentDetailSection)) {
        if (detailSection.sectionIdentifier == section.sectionIdentifier) {
          return [DEComponentDetailsSectionSource rowItemForDetailSection:section
                                                            parentSection:nil
                                                          flattenChildren:YES
                                                       itemIndexInSection:NSNotFound];
        }
      }
    }
    return obj;
  }];

  [_outlineView reloadData];

  // enumerate _topLevelEntries again because it's implicitly set in setEntries:
  for (NSUInteger i = 0; i < _topLevelEntries.count; ++i) {
    DEComponentDetailsRowItem *entry = _topLevelEntries[i];
    if (auto section = DESafeCastToClass(entry.item, DEComponentDetailSection)) {
      if ([[expandedSectionIds objectForKey:entry.section.sectionTitle] isEqualToString:section.sectionIdentifier] ||
          (topEntryCount == _topLevelEntries.count && [expandedIndices containsObject:@(i)])) {
        [_outlineView expandItem:entry];
      }
    }
  }

  NSInteger newSelectedItemIndex = [self findEquivalentItemIndex:selectedItem];
  if (newSelectedItemIndex != NSNotFound) {
    [self updateSelectionWithNewIndex:newSelectedItemIndex];
  }
}

- (void)updateSelectionWithNewIndex:(NSUInteger)index
{
  DEComponentDetailsRowItem *entry = DESafeCastToClass([_outlineView itemAtRow:index], DEComponentDetailsRowItem);
  if (entry.rowType == DEDetailsRowTypeGeneric || entry.rowType == DEDetailsRowTypeExpandableSection) {
    [_outlineView selectRowIndexes:[NSIndexSet indexSetWithIndex:index] byExtendingSelection:NO];
    [self registerRowWasSelected:index];
  }
}

- (void)registerRowWasSelected:(NSUInteger)index
{
  DEComponentDetailsRowItem *entry = DESafeCastToClass([_outlineView itemAtRow:index], DEComponentDetailsRowItem);
  [_outlineView scrollRowToVisible:index];
  [self->_dragDropDelegate didSelectItemAtIndex:entry.itemIndexInSection inSection:entry.section];
}

- (NSArray<NSNumber *> *)expandedRows
{
  NSMutableArray *expandedIndices = [NSMutableArray new];
  for (NSUInteger i = 0; i != _topLevelEntries.count; ++i) {
    DEComponentDetailsRowItem *entry = _topLevelEntries[i];
    if (auto section = DESafeCastToClass(entry.item, DEComponentDetailSection)) {
      if ([_outlineView isItemExpanded:entry]) {
        [expandedIndices addObject:@(i)];
      }
    }
  }
  return [expandedIndices copy];
}

#pragma mark - Drag/Drop Support

- (BOOL)outlineView:(NSOutlineView *)outlineView
         writeItems:(NSArray<DEComponentDetailsRowItem *> *)items
       toPasteboard:(NSPasteboard *)pasteboard
{
  if (!_dragDropDelegate) {
    return NO;
  }

  BOOL dragDropValid = YES;

  // Enumerate all items and build up info for the pasteboard
  for (DEComponentDetailsRowItem *item in items) {
    if (item.rowType == DEDetailsRowTypeFlatSection || item.rowType == DEDetailsRowTypeSpacer) {
      dragDropValid = NO;
    }

    if (![_dragDropDelegate canDragItemInSection:item.section]) {
      dragDropValid = NO;
    }

    if ([_dragDropDelegate isDefaultSection:item.item]) {
      dragDropValid = NO;
    }

    // Short circuit if we can
    if (!dragDropValid) {
      break;
    }
  }

  if (dragDropValid) {
    // Map the items to a dictionary representation so we can cache them on the pasteboard
    NSMutableDictionary<NSString *, id> *data = [NSMutableDictionary dictionary];
    NSArray<NSDictionary<NSString *, id> *> *mappedItems = [items map:^id(DEComponentDetailsRowItem *obj) {
      return [self dragDropRepresentationOfItem:obj];
    }];

    // Double check we didn't get any invalid items (nil after mapping)
    if (mappedItems.count != items.count) {
      return NO;
    }

    // Serialize and write to pasteboard
    data[kComponentDetailItemsPasteboardKey] = mappedItems;
    [pasteboard setPropertyList:data forType:kComponentDetailDragPasteboardType];
  }

  return dragDropValid;
}

- (void)outlineView:(NSOutlineView *)outlineView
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

- (NSDragOperation)outlineView:(DEOutlineView *)outlineView
                  validateDrop:(id<NSDraggingInfo>)info
                  proposedItem:(nullable DEComponentDetailsRowItem *)targetItem
            proposedChildIndex:(NSInteger)childIndex
{
  [outlineView clearCachedDragAndDropFeedbackViews];

  if (!_dragDropDelegate) {
    return NSDragOperationNone;
  }

  // Can't drop on top of anything.
  if (childIndex == NSOutlineViewDropOnItemIndex) {
    return NSDragOperationNone;
  }

  // Get the items from the pasteboard and validate them
  NSArray<DEComponentDetailsRowItem *> *items = [self _dragDropItemsFromPasteboard:info.draggingPasteboard];
  if (items.count == 0) {
    return NSDragOperationNone;
  }

  DEComponentDetailsRowItem *expandableItem =
    items.firstObject.rowType == DEDetailsRowTypeExpandableSection ? items.firstObject : nil;

  if ((targetItem && childIndex > targetItem.rows.count) || childIndex > _topLevelEntries.count) {
    return NSDragOperationNone;
  }

  NSUInteger indexToFindSection = childIndex == _topLevelEntries.count ? childIndex - 1 : childIndex;

  if (!targetItem && [self _isSection:_topLevelEntries[indexToFindSection]] && !expandableItem) {
    return NSDragOperationNone;
  }

  // We are dragging a category
  DEComponentDetailSection *dropSection;
  if (expandableItem) {
    // We are dragging it to the top of the categories. If there is no general category, this is allowed.
    if (targetItem) {
      if ([_outlineView isItemExpanded:targetItem]) {
        // Only drop at the end of a section to reorder
        if (targetItem.rows.count > childIndex) {
          return NSDragOperationNone;
        }
      }
      if (targetItem.itemIndexInSection == expandableItem.itemIndexInSection - 1 || targetItem == expandableItem) {
        // This would be maintaining the same order. No-op.
        return NSDragOperationNone;
      }
      dropSection = targetItem.section;
    } else {
      if ([_dragDropDelegate defaultSectionExists]) {
        return NSDragOperationNone;
      }
    }
  }

  if (!dropSection) {
    dropSection = targetItem ? targetItem.item : _topLevelEntries[indexToFindSection].section;
  }

  if (!dropSection) {
    return NSDragOperationNone;
  }

  NSMutableArray<DEComponentDetailSection *> *sections = [NSMutableArray new];
  for (DEComponentDetailsRowItem *item in items) {
    [sections addObject:item.section];
  }

  BOOL itemsAreValid = [_dragDropDelegate canMoveItemsInSections:[sections copy] toSection:dropSection];

  return itemsAreValid ? NSDragOperationMove : NSDragOperationNone;
}

- (BOOL)_isSection:(DEComponentDetailsRowItem *)row
{
  return row.rowType == DEDetailsRowTypeFlatSection || row.rowType == DEDetailsRowTypeExpandableSection;
}

- (BOOL)_rowItem:(DEComponentDetailsRowItem *)a isEquivalentTo:(DEComponentDetailsRowItem *)b
{
  if ([self _isSection:a] && [self _isSection:b]) {
    auto prevSection = DESafeCastToClass(a.item, DEComponentDetailSection);
    auto currentSection = DESafeCastToClass(b.item, DEComponentDetailSection);
    return prevSection.sectionIdentifier == currentSection.sectionIdentifier &&
      [prevSection.defaultItemName isEqualToString:currentSection.defaultItemName];
  } else if (a.rowType == DEDetailsRowTypeGeneric && b.rowType == DEDetailsRowTypeGeneric) {
    auto prevId = DESafeCastToProtocol(a.item, DEIdentifiable);
    auto currentId = DESafeCastToProtocol(b.item, DEIdentifiable);
    return prevId.identifier == currentId.identifier;
  }
  return NO;
}

- (NSInteger)findEquivalentItemIndex:(DEComponentDetailsRowItem *)item
{
  for (DEComponentDetailsRowItem *entry in _topLevelEntries) {
    if ([self _rowItem:entry isEquivalentTo:item]) {
      return [_outlineView rowForItem:entry];
    }

    if (entry.flattenChildren) {
      continue;
    }

    for (DEComponentDetailsRowItem *subentry in entry.rows) {
      if ([self _rowItem:subentry isEquivalentTo:item]) {
        return [_outlineView rowForItem:subentry];
      }
    }
  }
  return NSNotFound;
}

- (BOOL)outlineView:(DEOutlineView *)outlineView
         acceptDrop:(id<NSDraggingInfo>)info
               item:(nullable DEComponentDetailsRowItem *)targetItem
         childIndex:(NSInteger)childIndex
{
  if (!_dragDropDelegate) {
    return NO;
  }

  // Get the items from the pasteboard and tell the delegate that they have moved around
  NSArray<DEComponentDetailsRowItem *> *items = [self _dragDropItemsFromPasteboard:info.draggingPasteboard];

  NSUInteger indexToFindSection = childIndex == _topLevelEntries.count ? childIndex - 1 : childIndex;

  DEComponentDetailSection *dropSection;
  NSUInteger actualIndex;
  if (targetItem) {
    if (items.firstObject.rowType == DEDetailsRowTypeExpandableSection) {
      dropSection = targetItem.section;
      // We are dropping it one below this section
      actualIndex = targetItem.itemIndexInSection + 1;
    } else {
      dropSection = targetItem.item;
      actualIndex = childIndex;
    }
  } else {
    dropSection = _topLevelEntries[indexToFindSection].section;
    actualIndex = _topLevelEntries[childIndex].itemIndexInSection;
  }

  if (!dropSection) {
    return NO;
  }

  DEComponentDetailSectionIndexPairCollection *sectionIndexPairs = [self _processItemsForDrop:items];
  return [self->_dragDropDelegate moveItemsInSectionsAndIndexes:sectionIndexPairs
                                                      toSection:dropSection
                                                          index:actualIndex
                                                 updatedSection:^(DEComponentDetailSection *_Nonnull section) {
                                                   [self replaceSectionsWithSameSectionIdentifiers:@[ section ]];
                                                 }];
}

#pragma mark - Drag Drop Helpers

- (nullable NSArray<DEComponentDetailsRowItem *> *)_dragDropItemsFromPasteboard:(NSPasteboard *)pasteboard
{
  __block BOOL itemsAreValid = YES;
  NSDictionary<NSString *, id> *draggedItemsInfo = [pasteboard propertyListForType:kComponentDetailDragPasteboardType];
  NSArray<DEComponentDetailsRowItem *> *items = [draggedItemsInfo[kComponentDetailItemsPasteboardKey] map:^id(id obj) {
    // Map from a dictionary back to an item, the identifiers will persist so we can match these up
    DEComponentDetailsRowItem *item = [self itemReferenceForDragDropRepresentation:obj];
    if (!item) {
      itemsAreValid = NO;
    }
    return item;
  }];

  // *Something* has gone wrong here and the items don't match with our data, so prevent a drag/drop
  if (!itemsAreValid) {
    return nil;
  }
  return items;
}

- (DEComponentDetailSectionIndexPairCollection *)_processItemsForDrop:(NSArray<DEComponentDetailsRowItem *> *)items
{
  NSMutableArray *sectionIndexPairs = [NSMutableArray new];
  // Process the items
  for (DEComponentDetailsRowItem *item in items) {
    [sectionIndexPairs addObject:[DPair newWithFirst:item.section second:@(item.itemIndexInSection)]];
  }
  return [sectionIndexPairs copy];
}

NS_ASSUME_NONNULL_END

@end
