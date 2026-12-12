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

#import "DEInspectorView.h"

#import <stack>
#import <vector>

#import <DesktopUIUtils/NSView+DEAdditions.h>
#import <EditorLib/DECanvasController.h>
#import <EditorLib/DEEditorControllerInterface.h>
#import <EditorLib/DEPatchLibrary.h>
#import <EditorLib/DEPortValuesManager.h>
#import <Inspector/DEInspectorRow.h>
#import <Inspector/DEInspectorRowStackView.h>
#import <Inspector/DEInspectorSectionView.h>
#import <OrigamiStyles/NSColor+DEColors.h>
#import <DiamondPreferences/DEPreferences.h>
#import <Utils/DSetterDefines.h>
#import <ViewUtils/DEButton.h>

#import "DEInspectorScrollUtils.h"

using namespace diamond::inspector;

struct DataSourceCache {
  std::vector<NSUInteger> counts;
  std::vector<IdentifierRowMap> rows;
  std::vector<DEInspectorSectionView *> sections;
};

@interface DEInspectorView () <DEInspectorSectionViewDelegate>
@end

@implementation DEInspectorView {
  NSScrollView *_scrollView;
  DEView *_documentView;
  NSView<DESizable> *_customHeaderView;
  BOOL _needsReload;
  BOOL _needsReconfiguration;
  DataSourceCache _dataSourceCache;
  std::vector<DEInspectorSectionView *> _reuseSectionsPool;
}

- (instancetype)initWithPortValuesManager:(DEPortValuesManager *)portValuesManager
{
  self = [super initWithFrame:CGRectZero];
  if (!self) {
    return nil;
  }

  // On tahoe our inspector is transparent
  if (@available(macOS 26.0, *)) {
    self.backgroundColor = NSColor.clearColor;
  } else {
    self.backgroundColor = [NSColor deWashLightest];
  }

  _scrollView = [[NSScrollView alloc] initWithFrame:CGRectZero];
  _scrollView.hasHorizontalScroller = NO;
  _scrollView.hasVerticalRuler = YES;
  _scrollView.scrollerKnobStyle = NSScrollerKnobStyleDark;

  _documentView = [[DEView alloc] initWithFrame:CGRectZero];
  _documentView.autoresizingMask = (NSViewWidthSizable | NSViewHeightSizable);
  _documentView.backgroundColor = [NSColor clearColor];
  _scrollView.documentView = _documentView;
  _scrollView.drawsBackground = NO;

  [self addSubview:_scrollView];
  return self;
}

#pragma mark - Properties

- (void)setDataSource:(id<DEInspectorViewDataSource>)dataSource
{
  DSetterReturnIfEqualPointers_DOES_NOT_CHECK_OBJECT_EQUALITY_AND_SHOULD_RARELY_BE_USED(_dataSource, dataSource);
  _dataSource = dataSource;
  [self setNeedsReload];
}

- (const IdentifierRowMap &)rowsInSection:(NSUInteger)sectionIndex
{
  return _dataSourceCache.rows[sectionIndex];
}

#pragma mark - Scrolling

- (NSScrollView *)inspectorScrollView
{
  return _scrollView;
}

- (void)scrollRowToVisible:(const IdentifierRowPair &)pair
{
  NSView<DEInspectorRow> *row = pair.second;
  diamond::inspector::scrollRowToVisible(row);
}

#pragma mark - Lookup

- (const IdentifierRowPair)rowAtPoint:(const CGPoint &)point
{
  // Get the location of the pointer in our view
  const CGPoint locationInView = [self convertPoint:point toView:self];

  NSUInteger sectionIndex = 0;
  for (const IdentifierRowMap &sections : _dataSourceCache.rows) {
    // Grab our section view
    DEInspectorSectionView *sectionView = _dataSourceCache.sections.at(sectionIndex);
    sectionIndex++;

    // If we aren't expanded then just abort
    if (!sectionView.expanded) {
      continue;
    }

    // Process each row in the section and see if we hit test
    for (const auto &pair : sections) {
      NSView<DEInspectorRow> *row = pair.second;
      // Convert to the window first and then back to our view
      const CGRect rectInWindow = [row.superview convertRect:row.frame toView:nil];
      const CGRect rectInView = [self convertRect:rectInWindow fromView:nil];
      // Are we inside?
      if (CGRectContainsPoint(rectInView, locationInView)) {
        return pair;
      }
    }
  }

  // No-op
  return {DEIdentifierInvalid, nil};
}

#pragma mark - Layout & Display

- (void)layout
{
  [super layout];

  // Configure our header views now to ensure we have instances during our initial layout pass
  if (_needsReload && _dataSource) {
    [self _configureHeaderViews];
  }

  const CGRect bounds = self.bounds;
  const CGSize headerSize = [_customHeaderView sizeThatFits:CGSizeZero];

  CGFloat headerInset = 0;
  headerInset = self.safeAreaInsets.top;
  const CGRect headerFrame = {.origin = CGPointMake(bounds.origin.x, headerInset),
                              .size = {.width = CGRectGetWidth(bounds), .height = headerSize.height}};
  _customHeaderView.frame = headerFrame;

  _scrollView.frame = {.origin =
                         {
                           .x = CGRectGetMinX(bounds),
                           .y = CGRectGetMaxY(headerFrame),
                         },
                       .size = {
                         .width = CGRectGetWidth(bounds),
                         .height = CGRectGetMaxY(bounds) - CGRectGetMaxY(headerFrame),
                       }};

  if ([self canReload]) {
    _needsReload = NO;
    _needsReconfiguration = NO; // We're reloading the world, we don't need to change row states.

    // TODO: May need to happen after inspectorWillReloadData, but that removes
    // the action handler and we crash if a text view is focused when this happens then.
    for (auto it = _dataSourceCache.sections.rbegin(); it != _dataSourceCache.sections.rend(); ++it) {
      // We loop through the old sections in reverse order. That is because we are likely when reloading
      // to use the same sections in the same order. If we put them on the reuse stack in reverse order
      // then they'll be reused in the same order as before
      DEInspectorSectionView *section = *it;
      // Any section left in the reuse pool and not reused will be removed from superview
      _reuseSectionsPool.push_back(section);
    }

    [_dataSource inspectorWillReloadData:self];

    _dataSourceCache = DataSourceCache();
    _dataSourceCache = [self _reload];
    [_dataSource inspectorDidReloadData:self];
  }

  if ([self canReconfigure]) {
    _needsReconfiguration = NO;
    [_dataSource inspectorWillReconfigure:self];
    [self _reconfigure];
    [_dataSource inspectorDidReconfigure:self];
  }
  [self _layoutSectionsInRect:bounds];
}

- (void)_layoutSectionsInRect:(CGRect)rect
{
  CGRect frame = {.origin = rect.origin, .size = {rect.size.width, 0}};
  CGRect documentFrame = frame;
  for (DEInspectorSectionView *section : _dataSourceCache.sections) {
    frame.size.height = [section sizeThatFits:CGSizeZero].height;
    section.frame = frame;
    documentFrame = CGRectUnion(documentFrame, frame);
    frame.origin.y = CGRectGetMaxY(frame);
  }
  _documentView.frame = documentFrame;
}

- (BOOL)canReload
{
  return _needsReload && _dataSource;
}

- (BOOL)canReconfigure
{
  return _needsReconfiguration && _dataSource;
}

- (void)setNeedsReload
{
  _needsReload = YES;
  [self setNeedsLayout:YES];
}

- (void)setNeedsReconfiguration
{
  _needsReconfiguration = YES;
  [self setNeedsLayout:YES];
}

- (void)_configureHeaderViews
{
  _customHeaderView = [_dataSource customViewForInspector:self];
  [self addSubview:_customHeaderView];
}

/**
 _dataSourceCache is invalid inside this method. Don't touch it at all.
 */
- (DataSourceCache)_reload
{
  const NSUInteger numberOfSections = [_dataSource numberOfSectionsInInspector:self];

  std::vector<NSUInteger> rowCounts;
  rowCounts.reserve(numberOfSections);
  for (NSUInteger i = 0; i < numberOfSections; i++) {
    rowCounts.push_back([_dataSource inspector:self numberOfRowsInSection:i]);
  }

  std::vector<DEInspectorSectionView *> sections;
  sections.reserve(numberOfSections);
  std::vector<IdentifierRowMap> rows;
  rows.reserve(numberOfSections);
  for (NSUInteger sectionIndex = 0; sectionIndex < numberOfSections; sectionIndex++) {
    DEInspectorSectionView *section;
    if (!_reuseSectionsPool.empty()) {
      section = _reuseSectionsPool.back();
      _reuseSectionsPool.pop_back();
    } else {
      section = [DEInspectorSectionView new];
    }

    section.delegate = self;
    if (sectionIndex == 0) {
      section.hasHeader = NO;
      section.expanded = YES;
    } else {
      section.hasHeader = YES;
      const BOOL expanded = [_dataSource inspector:self isExpandedForSectionAtIndex:sectionIndex];
      section.expanded = expanded;
      section.title = [_dataSource inspector:self titleForSectionAtIndex:sectionIndex];
    }
    sections.push_back(section);
    const NSUInteger numberOfRows = rowCounts[sectionIndex];
    NSMutableArray<NSView<DEInspectorRow> *> *rowViews = [NSMutableArray arrayWithCapacity:numberOfRows];

    IdentifierRowMap rowsInSection;
    for (NSUInteger rowIndex = 0; rowIndex < numberOfRows; rowIndex++) {
      NSIndexPath *indexPath = [NSIndexPath indexPathForItem:rowIndex inSection:sectionIndex];
      const IdentifierRowPair row = [_dataSource inspector:self rowAtIndexPath:indexPath];
      if (row.second) {
        rowsInSection.insert(row);
        NSView<DEInspectorRow> *rowView = row.second;
        if ([rowView.superview isKindOfClass:[DEInspectorRowStackView class]]) {
          DEInspectorRowStackView *oldStackView = (DEInspectorRowStackView *)rowView.superview;
          if (oldStackView != section.stackView) {
            [oldStackView removeRow:rowView];
          }
        }

        // Make sure we force layout on reloaded views as they may have been last
        // laid out in a different context (e.g. with a different backing screen scale).
        [rowView setNeedsLayout];
        [rowViews addObject:rowView];
      }
    }
    [section setRows:rowViews];

    rows.push_back(rowsInSection);
    if (section.superview != _documentView) {
      // We try not to add and remove the same subview when reloading because it causes
      // a more expensive Core Animation commit. That might mean that the order of these
      // subviews relative to each other is a little odd, but that should be okay because
      // they don't intersect.
      [_documentView addSubview:section];
    }
  }

  for (const auto &unusedSection : _reuseSectionsPool) {
    // These sections are still in the pool so they weren't used. Remove from superview
    [unusedSection removeFromSuperview];
  }

  return (DataSourceCache) {.counts = rowCounts, .rows = rows, .sections = sections};
}

- (void)_reconfigure
{
  for (NSUInteger sectionIndex = 1; sectionIndex < _dataSourceCache.sections.size(); sectionIndex++) {
    _dataSourceCache.sections[sectionIndex].expanded = [_dataSource inspector:self
                                                  isExpandedForSectionAtIndex:sectionIndex];
  }
  for (const IdentifierRowMap &rowMap : _dataSourceCache.rows) {
    for (const auto &pair : rowMap) {
      [_dataSource inspector:self reconfigureRowWithIdentifier:pair.first];
    }
  }
}

#pragma mark - Expand/Collapse

/**
 We don't want to reload the inspector on expand/collapse. So we just toggle the arrow and then
 send an action up the responder chain so the editor can track the expanded sections.
 */
- (void)onArrowClickInSection:(DEInspectorSectionView *)section
{
  const BOOL expanded = !section.expanded; // toggle
  section.expanded = expanded;
  [self setNeedsLayout:YES]; // Note: not setNeedsReload

  NSMutableSet<NSString *> *mutableCategories = [DEPreferences.collapsedLayerPortCategories mutableCopy];
  if (expanded) {
    [mutableCategories removeObject:section.title];
  } else {
    [mutableCategories addObject:section.title];
  }
  DEPreferences.collapsedLayerPortCategories = [mutableCategories copy];
}

#pragma mark - Show/Hide Publish Buttons

/**
 Internally DEInspectorRow calls these same methods to update the port publish button visibility.
 The difference being that in response to dragging we always show the buttons as selected.

 The nasty part here is the downcast, but I'm not sure how to cleanly handle this with multiple row types.
 */
- (const std::pair<DEIdentifier, NSUInteger>)updateDraggingConnectionWithPoint:(const CGPoint &)pointInWindow
{
  const CGPoint locationInView = [self convertPoint:pointInWindow fromView:nil];
  const IdentifierRowPair &rowAtPoint = [self rowAtPoint:locationInView];
  std::pair<BOOL, NSUInteger> visibility = {NO, NSNotFound};

  // Update focused row to show publish button
  if ([rowAtPoint.second isKindOfClass:[DEInspectorRow class]]) {
    visibility = [(DEInspectorRow *)rowAtPoint.second updatePublishButtonVisibility:pointInWindow];
  }

  // Hide publish port on all other rows
  for (const IdentifierRowMap &map : _dataSourceCache.rows) {
    for (const auto &pair : map) {
      if (pair.first != rowAtPoint.first) {
        if ([pair.second isKindOfClass:[DEInspectorRow class]]) {
          [(DEInspectorRow *)pair.second hidePublishButtons];
        }
      }
    }
  }
  // If the whole port should be bound, or if a subport should be, return the portID.
  return {(visibility.first || (visibility.second != NSNotFound)) ? rowAtPoint.first : DEIdentifierInvalid,
          visibility.second};
}

@end
