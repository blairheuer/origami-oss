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

#import "DEInspectorAutocompletePopupView.h"

#import <DEReportObjC/DEReportObjC.h>

#import "DEInspectorAutocompleteCellView.h"
#import "DEInspectorColorPalette.h"

using namespace diamond::inspector;

@implementation DEInspectorAutocompletePopupView {
  NSArray<DEInspectorAutocompleteCellView *> *_cells;
}

- (instancetype)initWithFrame:(CGRect)frame options:(const std::vector<DEInspectorAutocompleteOption> &)options
{
  self = [super initWithFrame:frame];
  if (!self) {
    return nil;
  }

  _selectedIndex = NSNotFound; // Default to nothing selected
  _cells = cellsFromAutocompleteOptions(options);

  for (DEInspectorAutocompleteCellView *cell in _cells) {
    [self addSubview:cell];
  }

  self.backgroundColor = [NSColor whiteColor];

  return self;
}

- (BOOL)wantsLayoutOnBackingScaleFactorChange
{
  return YES;
}

- (BOOL)wantsUpdateLayer
{
  return YES;
}

- (void)updateLayer
{
  [super updateLayer];
  self.layer.cornerRadius = 2.f;
}

- (void)layout
{
  [super layout];

  const CGFloat cellHeight = DEInspectorAutocompleteCellView.defaultCellHeight;
  // Layout the cells in our view
  CGFloat origin = 0;
  for (DEInspectorAutocompleteCellView *cell in _cells) {
    // Position our cell
    cell.frame = CGRectMake(0, origin, self.bounds.size.width, cellHeight);
    cell.autoresizingMask = NSViewWidthSizable;

    origin += cellHeight;
  }
}

- (CGSize)sizeThatFits:(CGSize)size
{
  // Work out the text size of the longest label so we can adjust our popover size correctly
  CGFloat width = 0;
  for (DEInspectorAutocompleteCellView *cell in _cells) {
    CGFloat cellWidth = [cell sizeThatFits:size].width;
    if (cellWidth > width) {
      width = cellWidth;
    }
  }

  return (CGSize) {.width = width, .height = DEInspectorAutocompleteCellView.defaultCellHeight * _cells.count};
}

#pragma mark - Selection

- (void)selectNextItem
{
  if (_selectedIndex == NSNotFound || _selectedIndex == _cells.count - 1) {
    _selectedIndex = 0;
  } else {
    _selectedIndex++;
  }
  [self _updateSelection];
}

- (void)selectPreviousItem
{
  if (_selectedIndex == NSNotFound || _selectedIndex == 0) {
    _selectedIndex = _cells.count - 1;
  } else {
    _selectedIndex--;
  }
  [self _updateSelection];
}

- (void)selectItemAtIndex:(NSUInteger)index
{
  DEReportMustFixIfNot(index == NSNotFound || index < _cells.count, @"Index was out of bounds");
  _selectedIndex = index;
  [self _updateSelection];
}

- (NSUInteger)indexOfItemAtPosition:(CGPoint)position
{
  NSUInteger index = 0;
  for (DEInspectorAutocompleteCellView *cell in _cells) {
    if (CGRectContainsPoint(cell.frame, position)) {
      return index;
    }
    index++;
  }
  return NSNotFound;
}

- (void)_updateSelection
{
  [_cells enumerateObjectsUsingBlock:^(DEInspectorAutocompleteCellView *obj, NSUInteger idx, BOOL *stop) {
    obj.selected = (idx == self->_selectedIndex);
  }];
}

#pragma mark - Helpers

NS_INLINE NSArray<DEInspectorAutocompleteCellView *> *
cellsFromAutocompleteOptions(const std::vector<DEInspectorAutocompleteOption> &options)
{
  NSMutableArray<DEInspectorAutocompleteCellView *> *cells = [NSMutableArray new];
  for (const auto &option : options) {
    // Make a new cell view
    DEInspectorAutocompleteCellView *cell = [[DEInspectorAutocompleteCellView alloc] initWithFrame:CGRectZero
                                                                                             title:option.title
                                                                                          subtitle:option.subtitle
                                                                                          iconName:option.iconName];

    [cells addObject:cell];
  }

  // Return our cell views
  return cells;
}

@end
