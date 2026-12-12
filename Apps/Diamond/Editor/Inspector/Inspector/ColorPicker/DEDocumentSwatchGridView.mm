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

#import "DEDocumentSwatchGridView.h"

#import <Carbon/Carbon.h>
#import <DYDesktop/DYPushButton.h>
#import <DYLayout/DYLayout.h>
#import <Model/DEValue.h>
#import <OrigamiStyles/NSColor+DEColors.h>

#import "DEDashedBorderButton.h"
#import "DESwatchColorWell.h"

NS_ASSUME_NONNULL_BEGIN

static const CGFloat kSwatchSize = 27.0;
static const CGFloat kSelectedSwatchSize = 31.0;
static const CGFloat kSwatchSpacing = 12.0;
static const CGFloat kGridPaddingH = 8.0;
static const CGFloat kGridPaddingTop = 4.0;
static const CGFloat kGridPaddingBottom = 8.0;
static const CGFloat kUnselectedBorderWidth = 1.0;
static const CGFloat kSelectedBorderWidth = 3.0;

#pragma mark - DEDocumentSwatchGridView

@implementation DEDocumentSwatchGridView {
  DYContainer *_root;
  DYView *_backgroundView;
  DEDashedBorderButton *_addButton;
  DYNode *_addButtonNode;

  NSArray<DEValue *> *_swatches;
  NSMutableArray<DESwatchColorWell *> *_swatchWells;
  NSMutableArray<DYNode *> *_swatchNodes;
}

#pragma mark - Initialization

- (instancetype)initWithFrame:(NSRect)frameRect
{
  self = [super initWithFrame:frameRect];
  if (!self) {
    return nil;
  }

  _swatches = @[];
  _swatchWells = [NSMutableArray new];
  _swatchNodes = [NSMutableArray new];
  _selectedIndex = NSNotFound;

  // Create a separate backing view for the DYContainer (like DENotificationStyleView)
  _backgroundView = [DYView new];
  [self addSubview:_backgroundView];

  // Root container with grid direction for wrapping
  _root = [DYContainer newWithView:_backgroundView];
  _root.size = [DYSize fromCGSize:frameRect.size];
  _root.direction = DYContainerDirectionGrid;
  _root.alignment = DYAlignmentLeft;
  _root.horizontalSpacing = [DYSpacing Fixed:kSwatchSpacing];
  _root.verticalSpacing = [DYSpacing Fixed:kSwatchSpacing];
  _root.paddings = [DYEdgeInsets T:kGridPaddingTop R:kGridPaddingH B:kGridPaddingBottom L:kGridPaddingH];

  _addButton = [[DEDashedBorderButton alloc] init];
  _addButton.title = @"+";
  _addButton.font = [NSFont systemFontOfSize:16 weight:NSFontWeightLight];
  _addButton.contentTintColor = [NSColor deTextTertiary];
  _addButton.bezelStyle = NSBezelStyleSmallSquare;
  _addButton.target = self;
  _addButton.action = @selector(_addButtonClicked:);

  _addButtonNode = DYPushButtonAdjustNode([DYNode newWithView:_addButton]);
  _addButtonNode.size = [DYSize Same:[DYDimension Fixed:kSwatchSize]];
  [_root addChild:_addButtonNode];

  return self;
}

#pragma mark - Layout

- (void)setFrame:(NSRect)frame
{
  [super setFrame:frame];
  _root.size = [DYSize fromCGSize:frame.size];
  [_root layoutIfNeeded];
}

#pragma mark - Public

- (void)setSwatches:(NSArray<DEValue *> *)swatches
{
  _swatches = [swatches copy];
  [self _rebuildSwatchWells];
}

- (void)setSelectedIndex:(NSUInteger)selectedIndex
{
  if (selectedIndex != NSNotFound && selectedIndex >= _swatchWells.count) {
    return;
  }

  [self _updateSelectionToIndex:selectedIndex];
}

- (CGFloat)preferredHeight
{
  CGFloat availableWidth = self.bounds.size.width - 2 * kGridPaddingH;
  if (availableWidth <= 0) {
    availableWidth = 280 - 2 * kGridPaddingH;
  }

  NSUInteger itemCount = _swatches.count + 1;
  NSUInteger itemsPerRow = MAX(1, (NSUInteger)((availableWidth + kSwatchSpacing) / (kSwatchSize + kSwatchSpacing)));
  NSUInteger rowCount = (itemCount + itemsPerRow - 1) / itemsPerRow;
  return kGridPaddingBottom + rowCount * kSwatchSize + MAX(0, (NSInteger)rowCount - 1) * kSwatchSpacing;
}

#pragma mark - Grid Building

- (void)_rebuildSwatchWells
{
  // Remove existing swatch nodes from layout tree
  for (DYNode *node in _swatchNodes) {
    [_root removeChild:node];
  }
  [_swatchNodes removeAllObjects];

  // Remove existing wells from view hierarchy
  for (DESwatchColorWell *well in _swatchWells) {
    [well removeFromSuperview];
  }
  [_swatchWells removeAllObjects];

  // Remove add button temporarily (we'll re-add it at the end)
  [_root removeChild:_addButtonNode];

  // Create new wells and add them to the layout tree
  for (NSUInteger i = 0; i < _swatches.count; i++) {
    DEValue *value = _swatches[i];
    BOOL isSelected = (i == _selectedIndex);

    DESwatchColorWell *well = [[DESwatchColorWell alloc] initWithFrame:NSZeroRect];
    well.value = value;
    well.wantsLayer = YES;
    well.layer.cornerRadius = 4.0;
    well.selected = isSelected;
    [self _updateBorderForWell:well selected:isSelected];
    [well setTarget:self forClickAction:@selector(_swatchClicked:)];

    DYNode *wellNode = [DYNode newWithView:(id<DYViewProtocol>)well];
    CGFloat size = isSelected ? kSelectedSwatchSize : kSwatchSize;
    wellNode.size = [DYSize W:[DYDimension Fixed:size] H:[DYDimension Fixed:size]];

    [_root addChild:wellNode];
    [_swatchWells addObject:well];
    [_swatchNodes addObject:wellNode];
  }

  // Re-add the add button at the end
  [_root addChild:_addButtonNode];

  [_root layoutIfNeeded];
}

#pragma mark - Selection

- (void)_updateSelectionToIndex:(NSUInteger)index
{
  // First update the previously selected well to now be unselected
  if (_selectedIndex != NSNotFound && _selectedIndex < _swatchWells.count) {
    DESwatchColorWell *oldWell = _swatchWells[_selectedIndex];
    oldWell.selected = NO;
    [self _updateBorderForWell:oldWell selected:NO];

    DYNode *oldNode = _swatchNodes[_selectedIndex];
    oldNode.size = [DYSize W:[DYDimension Fixed:kSwatchSize] H:[DYDimension Fixed:kSwatchSize]];
  }

  _selectedIndex = index;

  // Update the newly selected well and its border
  if (_selectedIndex != NSNotFound && _selectedIndex < _swatchWells.count) {
    DESwatchColorWell *newWell = _swatchWells[_selectedIndex];
    newWell.selected = YES;
    [self _updateBorderForWell:newWell selected:YES];

    DYNode *newNode = _swatchNodes[_selectedIndex];
    newNode.size = [DYSize W:[DYDimension Fixed:kSelectedSwatchSize] H:[DYDimension Fixed:kSelectedSwatchSize]];
  }

  [_root layoutIfNeeded];
}

- (void)_updateBorderForWell:(DESwatchColorWell *)well selected:(BOOL)selected
{
  if (selected) {
    well.layer.borderWidth = kSelectedBorderWidth;
    well.layer.borderColor = [NSColor controlAccentColor].CGColor;
  } else {
    well.layer.borderWidth = kUnselectedBorderWidth;
    well.layer.borderColor = [NSColor deColorPickerBorder].CGColor;
  }
}

#pragma mark - Actions

- (void)_swatchClicked:(DESwatchColorWell *)sender
{
  NSUInteger index = [_swatchWells indexOfObject:sender];
  if (index == NSNotFound) {
    return;
  }

  [self _updateSelectionToIndex:index];
  [self.window makeFirstResponder:self];
  [_delegate swatchGridView:self didSelectSwatchAtIndex:index];
}

- (void)_addButtonClicked:(id)sender
{
  [_delegate swatchGridViewDidRequestAddSwatch:self];
}

#pragma mark - Keyboard

- (BOOL)acceptsFirstResponder
{
  return YES;
}

- (void)keyDown:(NSEvent *)event
{
  if (event.keyCode == kVK_Delete || event.keyCode == kVK_ForwardDelete) {
    if (_selectedIndex != NSNotFound && _selectedIndex < _swatches.count) {
      [_delegate swatchGridView:self didRequestDeleteSwatchAtIndex:_selectedIndex];
    }
    return;
  }
  [super keyDown:event];
}

@end

NS_ASSUME_NONNULL_END
