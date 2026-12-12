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

#import "DEComponentDetailViewController.h"

#import <DEView/DEView.h>
#import <DYDesktop/DYDividerNode.h>
#import <DYDesktop/DYView.h>
#import <DYLayout/DYLayout.h>
#import <OrigamiStyles/NSColor+DEColors.h>
#import <Utils/DSetterDefines.h>
#import <Utils/NSArray+DAdditions.h>
#import <ViewUtils/DEComponentDetailExpandableHeaderRowView.h>
#import <ViewUtils/DEComponentDetailPortRowView.h>
#import <ViewUtils/DEComponentDetailsSectionSource.h>

#import "DEComponentDetailAction+Internal.h"
#import "DEComponentDetailHeaderRowView.h"
#import "DEComponentDetailRowView.h"
#import "DEOutlineView.h"

static NSString *const kDefaultRowIdentifier = @"DefaultRowIdentifier";
static NSString *const kDefaultColumnIdentifier = @"DefaultColumnIdentifier";
static NSString *const kDefaultHeaderRowIdentifier = @"DefaultHeaderRowIdentifier";
static NSString *const kExpandableHeaderRowIdentifier = @"ExpandableHeaderRowIdentifier";
static NSString *const kDefaultSpacerRowIdentifier = @"DefaultSpacerRowIdentifier";
static NSString *const kDetailSectionItemRowIdentifier = @"DefaultItemRowIdentifier";
static NSString *const kPortItemRowIdentifier = @"PortItemRowIdentifier";
static const NSUInteger kDefaultComponentColumnWidth = 200;

@interface DEComponentDetailViewController () <DEOutlineViewDelegate, DEComponentDetailActionBasedRowViewDelegate> {
  // Keep track of our detail view controller
  __kindof DYViewController *_detailViewController;

  // Our internal outline view/stack views for content
  DEOutlineView *_outlineView;
  NSScrollView *_scrollView;

  // Helper model to flatten out sections into a single list of contiguous items
  DEComponentDetailsSectionSource *_sectionsOrganizer;
  DYView *_detailContainerView;
  DYContainer *_detailContainer;
}
@end

@implementation DEComponentDetailViewController

- (instancetype)initWithDelegate:(id<DEComponentDetailViewAndDragDelegate>)delegate
{
  self = [super initWithNibName:nil bundle:nil];
  if (!self) {
    return nil;
  }
  _delegate = delegate;
  return self;
}

- (void)viewDidLoad
{
  [super viewDidLoad];

  // +-------------+--------------+
  // |             |              |
  // |             |              |
  // |             |              |
  // |             |              |
  // |             |              |
  // |   Outline   |   Content    |
  // |    View     |              |
  // |             |              |
  // |             |              |
  // |             |              |
  // |             |              |
  // |             |              |
  // +-------------+--------------+
  self.root.direction = DYContainerDirectionHorizontal;
  self.root.identifier = [NSString stringWithFormat:@"%@ <%p>", NSStringFromClass(self.class), self];

  // Outline View
  _outlineView = [[DEOutlineView alloc] initWithFrame:CGRectZero];
  _outlineView.delegate = self;
  _outlineView.target = self;
  _outlineView.headerView = nil;
  _outlineView.allowsMultipleSelection = YES;
  _outlineView.autoresizesOutlineColumn = false;
  _outlineView.indentationPerLevel = 12.0;
  _outlineView.rowHeight = 28.0;
  _outlineView.allowsEmptySelection = true;
  _outlineView.selectionHighlightStyle = NSTableViewSelectionHighlightStyleRegular;
  _outlineView.backgroundColor = [NSColor deWashLight];
  _outlineView.nextResponder = self;

  NSTableColumn *c = [[NSTableColumn alloc] initWithIdentifier:kDefaultColumnIdentifier];
  c.editable = NO;
  [_outlineView addTableColumn:c];
  [_outlineView setOutlineTableColumn:c];

  _scrollView = [[NSScrollView alloc] initWithFrame:CGRectZero];
  _scrollView.hasVerticalScroller = YES;
  _scrollView.verticalScroller.alphaValue = 0.0;
  _scrollView.hasHorizontalScroller = NO;
  _scrollView.documentView = _outlineView;
  _scrollView.contentInsets = NSEdgeInsetsMake(4.0, 4.0, 4.0, 4.0);
  _scrollView.automaticallyAdjustsContentInsets = NO;
  _scrollView.backgroundColor = [NSColor deWashLight];

  DYNode *const outlineViewNode = [DYNode newWithView:(id<DYViewProtocol>)_scrollView];
  outlineViewNode.size = [DYSize W:[DYDimension Fixed:kDefaultComponentColumnWidth] H:DYDimension.Grow];
  [self.root addChild:outlineViewNode];

  DYDividerNode *const divider = [[DYDividerNode alloc] initWithColor:[NSColor deUIBlack10]
                                                        withThickness:1
                                                            direction:DYDividerDirectionVertical];
  [self.root addChild:divider];

  _detailContainerView = [DYView new];
  _detailContainerView.backgroundColor = NSColor.deWashLightest;
  _detailContainer = [DYContainer newWithView:_detailContainerView];
  _detailContainer.size = [DYSize W:DYDimension.Grow H:DYDimension.Grow];
  [self.root addChild:_detailContainer];
}

- (void)setDetailViewController:(__kindof DYViewController *)detailViewController
{
  DSetterReturnIfEqualPointers_DOES_NOT_CHECK_OBJECT_EQUALITY_AND_SHOULD_RARELY_BE_USED(_detailViewController,
                                                                                        detailViewController);

  if (_detailViewController) {
    [_detailViewController removeFromParentViewController];
    [_detailViewController.view removeFromSuperview];
  }
  _detailViewController = detailViewController;
  [self addChildViewController:detailViewController];
  _detailViewController.view.frame = _detailContainerView.bounds;
  [_detailContainerView addSubview:(id<DYViewProtocol>)_detailViewController.view];
  if (self.preventDetailViewControllerHavingInitialFirstResponder) {
    [self.view.window makeFirstResponder:nil];
  }
}

- (void)viewDidAppear
{
  [super viewDidAppear];
  if (self.preventDetailViewControllerHavingInitialFirstResponder) {
    [self.view.window makeFirstResponder:nil];
  }
}

#pragma mark - Data

- (void)setDelegate:(id<DEComponentDetailViewAndDragDelegate>)delegate
{
  _delegate = delegate;
  if (_sectionsOrganizer) {
    _sectionsOrganizer.dragDropDelegate = delegate;
  }
}

- (void)setSections:(NSArray<DEComponentDetailSection *> *)sections
{
  DSetterReturnIfEqualPointers_DOES_NOT_CHECK_OBJECT_EQUALITY_AND_SHOULD_RARELY_BE_USED(_sections, sections);
  _sections = sections;
  if (!_sectionsOrganizer) {
    _sectionsOrganizer = [[DEComponentDetailsSectionSource alloc] initWithSections:sections
                                                                       outlineView:_outlineView
                                                                          delegate:_delegate];
    _outlineView.dataSource = _sectionsOrganizer;
  } else {
    [_sectionsOrganizer replaceSectionsWithSameSectionIdentifiers:sections];
  }

  // Default to a sane selection if we can
  if (_outlineView.selectedRow == -1 && _sectionsOrganizer.initialSelectedItemIndex != NSNotFound) {
    [_outlineView selectRowIndexes:[NSIndexSet indexSetWithIndex:_sectionsOrganizer.initialSelectedItemIndex]
              byExtendingSelection:NO];
    [_delegate didSelectItemAtIndex:_sectionsOrganizer.initialSelectedItemIndexInSection
                          inSection:_sectionsOrganizer.initialSelectedSection];
  }
}

- (void)reloadSections:(NSArray<DEComponentDetailSection *> *)sections
{
  [_sectionsOrganizer replaceSectionsWithSameSectionIdentifiers:sections];
}

- (NSArray<NSNumber *> *)expandedRows
{
  return [_sectionsOrganizer expandedRows];
}

- (NSInteger)currentSelection
{
  return _outlineView.selectedRow;
}

- (NSArray<id> *)selectedRepresentedObjects
{
  return [_sectionsOrganizer representedObjectsAtIndexes:_outlineView.selectedRowIndexes];
}

- (DEComponentDetailSection *)selectedSection
{
  return _sectionsOrganizer.selectedSection;
}

- (void)initStateWithExpandedRows:(NSArray<NSNumber *> *)rows selection:(NSInteger)selection
{
  NSMutableArray *rowsToExpand = [NSMutableArray new];
  for (NSNumber *row in rows) {
    [rowsToExpand addObject:[_outlineView itemAtRow:row.intValue]];
  }
  for (id item in rowsToExpand) {
    [_outlineView expandItem:item];
  }
  [_sectionsOrganizer updateSelectionWithNewIndex:selection];
}

- (void)selectRepresentedObject:(id)representedObject
{
  NSInteger index = [_sectionsOrganizer indexForRepresentedObject:representedObject];
  if (index != NSNotFound) {
    [_sectionsOrganizer updateSelectionWithNewIndex:index];
  }
}

- (void)selectRepresentedObjects:(NSArray<id> *)representedObjects
{
  if (representedObjects.count == 0) {
    return;
  }

  NSMutableIndexSet *indexSet = [NSMutableIndexSet indexSet];
  for (id obj in representedObjects) {
    NSInteger index = [_sectionsOrganizer indexForRepresentedObject:obj];
    if (index != NSNotFound) {
      [indexSet addIndex:index];
    }
  }

  if (indexSet.count > 0) {
    [_outlineView selectRowIndexes:indexSet byExtendingSelection:NO];
    // Notify delegate about the first selected item to update the detail view
    NSInteger firstIndex = indexSet.firstIndex;
    id item = [_outlineView itemAtRow:firstIndex];
    if (item) {
      [_sectionsOrganizer matchItem:item
        section:^(DEComponentDetailSection *_Nonnull section, DEDetailsRowType type) {
        }
        item:^(id _Nonnull representedObject, DEComponentDetailSection *_Nonnull section, NSUInteger sectionIndex) {
          [self->_delegate didSelectItemAtIndex:sectionIndex inSection:section];
        }
        spacer:^ {
        }];
    }
  }
}

- (void)selectCategoryWithTitle:(NSString *)title section:(DEComponentDetailSection *)section
{
  NSInteger index = [_sectionsOrganizer indexForDetailSectionWithTitle:title section:section];
  if (index != NSNotFound) {
    [_sectionsOrganizer updateSelectionWithNewIndex:index];
  }
}

NS_INLINE DEComponentDetailAction *_prepareActionForRow(DEComponentDetailAction *action,
                                                        id representedObject,
                                                        NSUInteger rowIndex,
                                                        DEComponentDetailSection *section)
{
  action.section = section;
  action.rowIndex = rowIndex;
  action.representedObject = representedObject;
  return action;
}

#pragma mark - NSOutlineViewDelegate

- (NSTableRowView *)outlineView:(DEOutlineView *)outlineView rowViewForItem:(id)item
{
  // We use a custom row view to handle selection / highlight feedback.
  DEOutlineRowView *rowView = [outlineView makeViewWithIdentifier:kDefaultRowIdentifier owner:self];
  if (!rowView) {
    rowView = [[DEOutlineRowView alloc] initWithFrame:NSZeroRect];
    rowView.identifier = kDefaultRowIdentifier;
  }

  return rowView;
}

- (NSView *)outlineView:(NSOutlineView *)outlineView viewForTableColumn:(NSTableColumn *)tableColumn item:(id)item
{
  __block __kindof DEComponentDetailActionBasedRowView *rowView;
  auto __weak weakSelf = self;

  // Is this item a section or an item inside of a section?
  [_sectionsOrganizer matchItem:item
    section:^(DEComponentDetailSection *_Nonnull section, DEDetailsRowType type) {
      if (type == DEDetailsRowTypeExpandableSection) {
        rowView = [outlineView makeViewWithIdentifier:kExpandableHeaderRowIdentifier owner:self];
        if (!rowView) {
          rowView = [[DEComponentDetailExpandableHeaderRowView alloc] initWithFrame:CGRectZero];
          rowView.identifier = kExpandableHeaderRowIdentifier;
        }
      } else {
        rowView = [outlineView makeViewWithIdentifier:kDefaultHeaderRowIdentifier owner:self];
        if (!rowView) {
          rowView = [[DEComponentDetailHeaderRowView alloc] initWithFrame:CGRectZero];
          rowView.identifier = kDefaultHeaderRowIdentifier;
        }
      }
      rowView.titleField.stringValue = section.sectionTitle.capitalizedString;
      rowView.action = _prepareActionForRow(section.actionForSection, nil, NSNotFound, section);
      rowView.delegate = weakSelf;
    }
    item:^(id _Nonnull representedObject, DEComponentDetailSection *_Nonnull section, NSUInteger sectionIndex) {
      if ([section identifierForRowAtIndex:sectionIndex] == kComponentDetailSectionRowItemIdentifier) {
        rowView = [outlineView makeViewWithIdentifier:kDetailSectionItemRowIdentifier owner:self];
        if (!rowView) {
          rowView = [[DEComponentDetailRowView alloc] initWithFrame:CGRectZero];
          rowView.identifier = kDetailSectionItemRowIdentifier;
        }
      } else {
        rowView = [outlineView makeViewWithIdentifier:kPortItemRowIdentifier owner:self];
        if (!rowView) {
          rowView = [[DEComponentDetailPortRowView alloc] initWithFrame:CGRectZero];
          rowView.identifier = kPortItemRowIdentifier;
        }
      }
      rowView.titleField.stringValue = [section titleForRowAtIndex:sectionIndex];
      rowView.action =
        _prepareActionForRow([section actionForRowAtIndex:sectionIndex], representedObject, sectionIndex, section);
      rowView.altAction =
        _prepareActionForRow([section altActionForRowAtIndex:sectionIndex], representedObject, sectionIndex, section);
      rowView.delegate = weakSelf;
    }
    spacer:^{
      rowView = [outlineView makeViewWithIdentifier:kDefaultSpacerRowIdentifier owner:self];
      if (!rowView) {
        rowView = [[DEComponentDetailHeaderRowView alloc] initWithFrame:CGRectZero];
        rowView.identifier = kDefaultSpacerRowIdentifier;
      }
      rowView.delegate = weakSelf;
    }];

  return rowView;
}

- (NSIndexSet *)outlineView:(NSOutlineView *)outlineView
  selectionIndexesForProposedSelection:(NSIndexSet *)proposedSelectionIndexes
{
  if ([_sectionsOrganizer areIndexesSelectable:proposedSelectionIndexes]) {
    return proposedSelectionIndexes;
  }
  return outlineView.selectedRowIndexes;
}

- (CGFloat)outlineView:(NSOutlineView *)outlineView heightOfRowByItem:(id)item
{
  __block CGFloat height = 24.f;
  [_sectionsOrganizer matchItem:item
    section:^(DEComponentDetailSection *_Nonnull section, DEDetailsRowType rowType) {
    }
    item:^(id _Nonnull representedObject, DEComponentDetailSection *_Nonnull section, NSUInteger sectionIndex) {
    }
    spacer:^{
      height = 8;
    }];
  return height;
}

#pragma mark - DEOutlineViewMenuDataSource

- (void)rightMouseDown:(NSEvent *)event
{
  NSInteger row = [_outlineView rowAtPoint:[_outlineView convertPoint:event.locationInWindow fromView:nil]];
  if (row < 0) {
    return;
  }

  DEComponentDetailActionBasedRowView *rowView = [[_outlineView rowViewAtRow:row makeIfNecessary:NO] viewAtColumn:0];

  if (rowView.altAction) {
    [_delegate componentDetailViewController:self didInvokeAction:rowView.altAction];
  }
}

#pragma mark - DEComponentDetailActionBasedRowViewDelegate

- (void)rowView:(DEComponentDetailActionBasedRowView *)view invokedAction:(DEComponentDetailAction *)action
{
  [_delegate componentDetailViewController:self didInvokeAction:action];
}

#pragma mark - DEOutlineView Keyboard Handling

- (void)delete:(id)sender
{
  if ([_outlineView numberOfSelectedRows] == 0) {
    return;
  }

  NSMutableIndexSet *selectedRowIndexes = [[_outlineView selectedRowIndexes] mutableCopy];
  while (selectedRowIndexes.count > 0) {
    // process the last index first so that it will not shift indices as it goes
    const NSUInteger idx = selectedRowIndexes.lastIndex;
    const id rowItem = [_outlineView itemAtRow:idx];
    __block DEComponentDetailAction *removeAction;
    if (rowItem) {
      [_sectionsOrganizer matchItem:rowItem
        section:^(DEComponentDetailSection *_Nonnull section, DEDetailsRowType) {
          // TODO support category section deletion
        }
        item:^(id _Nonnull representedObject, DEComponentDetailSection *_Nonnull section, NSUInteger sectionIndex) {
          // Currently the only action for row items is the delete action
          removeAction = [section actionForRowAtIndex:sectionIndex];
          removeAction.representedObject = representedObject;
        }
        spacer:^ {
        }];

      if (removeAction) {
        [_delegate componentDetailViewController:self didInvokeAction:removeAction];
      }
      [selectedRowIndexes removeIndex:idx];
    }
  }
}

@end
