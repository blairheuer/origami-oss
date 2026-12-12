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

#import "DEOutlineView.h"

#import <objc/runtime.h>

#import <QuartzCore/QuartzCore.h>

#import <Carbon/Carbon.h>
#import <OrigamiStyles/NSColor+DEColors.h>
#import <QPLOrigamiStudioModule/QPLOrigamiStudioModule.h>
#import <Utils/DRunLoopObserver.h>
#import <perflogger/c_api/qpl.h>
#import <perfloggerbase/ActionIds.h>

#define DEOUTLINEVIEW_DISABLE_ANIMATIONS(action)                                                                       \
  [NSAnimationContext beginGrouping];                                                                                  \
  [[NSAnimationContext currentContext] setDuration:0.0];                                                               \
  action;                                                                                                              \
  [NSAnimationContext endGrouping];

NSString *const kIgnoreDelegateCallbacksForSelectionChange = @"kIgnoreDelegateCallbacksForSelectionChange";

@implementation DEOutlineView {
  BOOL _measuringPerf;
  NSIndexSet *_mouseDownSelectionIndexes;
}

@dynamic delegate;

// @lint-ignore TURBINELINT premain-objc-load
+ (void)load
{
  // This safely tints the drag + drop line indicator to be the same color as the rest of selections within Origami.
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    // @lint-ignore TURBINELINT nsclassfromstring-on-meta-class
    Class draggingDestinationViewClass = NSClassFromString(@"NSDraggingDestinationView");
    if (draggingDestinationViewClass != nil) {
      Method color = class_getInstanceMethod(draggingDestinationViewClass, @selector(color));
      if (color != nil) {
        method_setImplementation(color, imp_implementationWithBlock(^NSColor * {
                                   return [NSColor fbeAccentColor];
                                 }));
      }
    }
  });
}

@dynamic dataSource;

- (void)clearCachedDragAndDropFeedbackViews
{
  // Clear out any current drop operations on the outline view.
  [self setDropRow:-1 dropOperation:NSTableViewDropOn];
  [self setDropRow:-1 dropOperation:NSTableViewDropAbove];

  // Reset the appearance of all visible rows.
  NSRange visibleRowRange = [self rowsInRect:self.visibleRect];
  for (NSInteger row = visibleRowRange.location; row < visibleRowRange.location + visibleRowRange.length; row++) {
    NSTableRowView *rowView = [self rowViewAtRow:row makeIfNecessary:NO];
    rowView.targetForDropOperation = NO;
    rowView.selected = NO;
  }
}

- (void)suppressSelectionHighlightForDrag
{
  NSRange visibleRowRange = [self rowsInRect:self.visibleRect];
  for (NSInteger row = visibleRowRange.location; row < visibleRowRange.location + visibleRowRange.length; row++) {
    [self rowViewAtRow:row makeIfNecessary:NO].selected = NO;
  }
}

- (BOOL)isFlipped
{
  return YES;
}

- (void)measureTimeForItemToggle
{
  if (!_measuringPerf) {
    _measuringPerf = YES; // Only measure one at a time

    // We don't know if the item is being expanded / collapsed because of direct user interaction
    // or because of a different change (such as an inserted layer). It is okay to accidentally
    // measure the layer list time in these other cases, but we generally want only the direct
    // user interactions. Our hueristic is whether the mouse is in the layer list, and whether
    // we are currently measuring a CHANGE_CONTAINER event.
    CGPoint screenMouseLocation = [self.window convertPointFromScreen:[NSEvent mouseLocation]];
    CGPoint viewMouseLocation = [self convertPoint:screenMouseLocation fromView:nil];
    const int32_t changeContainerMarker = QPLOrigamiStudioModule.CHANGE_CONTAINER;
    if ([self mouse:viewMouseLocation inRect:self.bounds] &&
        !QPLMarkerIsOn(changeContainerMarker, kQPLDefaultInstanceKey)) {
      const int32_t marker = QPLOrigamiStudioModule.TOGGLE_LAYER_GROUP_EXPAND;
      QPLMarkerStart(marker, kQPLDefaultInstanceKey);

      // We mark the action as finished when we get to the next runloop. This should allow the measurement
      // to include to time for layout and drawing to happen in this runloop.
      [DRunLoopObserver performOnNextRunloop:^{
        QPLMarkerEnd(marker, kQPLDefaultInstanceKey, PerfLoggerActions.SUCCESS);
        self->_measuringPerf = NO;
      }];
    } else {
      // Not actually going to measure these. Next runloop re-enable the flag to measure
      [DRunLoopObserver performOnNextRunloop:^{
        self->_measuringPerf = NO;
      }];
    }
  }
}

- (void)expandItem:(id)item expandChildren:(BOOL)expandChildren
{
  [self measureTimeForItemToggle];
  DEOUTLINEVIEW_DISABLE_ANIMATIONS([super expandItem:item expandChildren:expandChildren]);
}

- (void)expandItem:(id)item
{
  DEOUTLINEVIEW_DISABLE_ANIMATIONS([super expandItem:item]);
}

- (void)collapseItem:(id)item collapseChildren:(BOOL)collapseChildren
{
  [self measureTimeForItemToggle];
  DEOUTLINEVIEW_DISABLE_ANIMATIONS([super collapseItem:item collapseChildren:collapseChildren]);
}

- (void)collapseItem:(id)item
{
  DEOUTLINEVIEW_DISABLE_ANIMATIONS([super collapseItem:item]);
}

- (void)layout
{
  [super layout];

  if (_layoutChangedBlock != nil) {
    _layoutChangedBlock();
  }
}

#pragma mark - Dragging

- (void)draggingExited:(nullable id<NSDraggingInfo>)sender
{
  [super draggingExited:sender];
  if (_draggingExitedBlock) {
    _draggingExitedBlock();
  }
}

- (NSImage *)dragImageForRowsWithIndexes:(NSIndexSet *)dragRows
                            tableColumns:(NSArray<NSTableColumn *> *)tableColumns
                                   event:(NSEvent *)dragEvent
                                  offset:(NSPointPointer)dragImageOffset
{
  __block CGSize imageSize = CGSizeZero;

  // Get all the rows and compute the size of the group to be rendered.
  NSMutableArray<NSTableRowView *> *tableRowViews = [NSMutableArray array];
  [dragRows enumerateIndexesUsingBlock:^(NSUInteger idx, BOOL *stop) {
    NSTableRowView *tableRowView = [self rowViewAtRow:idx makeIfNecessary:NO];
    if (tableRowView != nil) {
      [tableRowViews addObject:tableRowView];
      imageSize.height += tableRowView.bounds.size.height;
      imageSize.width = MAX(tableRowView.bounds.size.width, imageSize.width);
    }
  }];

  // Draw each layer into an image to be shown when dragging.
  NSImage *image = [[NSImage alloc] initWithSize:imageSize];
  {
    [image lockFocusFlipped:YES];

    CGContextRef ctx = (CGContextRef)[NSGraphicsContext currentContext].graphicsPort;
    CGContextBeginTransparencyLayerWithRect(ctx, CGRectMake(0.0, 0.0, imageSize.width, imageSize.height), nil);
    CGContextClearRect(ctx, CGRectMake(0.0, 0.0, imageSize.width, imageSize.height));

    // Since we can be selecting arbitrary rows that'll have their own corner radii, draw a background to fill in those weird gaps.
    CGPathRef path =
      CGPathCreateWithRoundedRect(CGRectMake(0.0, 0.0, imageSize.width, imageSize.height), 4.0, 4.0, nil);
    CGContextAddPath(ctx, path);
    CGPathRelease(path);
    [[NSColor fbeAccentColor] setFill];
    CGContextFillPath(ctx);
    CGContextTranslateCTM(ctx, 4.0, 0.0);

    // Render each row's column sequentially.
    for (NSTableRowView<DEOutlineViewDraggableRowView> *tableRowView in tableRowViews) {
      NSView *columnView = (NSView *)[tableRowView viewAtColumn:0];

      // Stretch the column view to fill the area holding all the dragged rows.
      const CGRect previousBounds = columnView.bounds;
      columnView.bounds = CGRectMake(0.0, 0.0, imageSize.width, tableRowView.bounds.size.height);

      if ([tableRowView prepareForDrawingForDragAndDrop]) {
        [tableRowView setNeedsDisplay:YES];
        [tableRowView displayIfNeeded];
      }

      // If the row wasn't selected, but is still being dragged, mark its selection state so it renders correctly.
      const BOOL tableRowAlreadySelected = tableRowView.selected;
      if (!tableRowAlreadySelected) {
        tableRowView.selected = YES;
        [tableRowView setNeedsDisplay:YES];
      }

      // Render the column view.
      [columnView.layer renderInContext:ctx];
      CGContextTranslateCTM(ctx, 0.0, tableRowView.bounds.size.height);

      // If the row wasn't selected, but is still being dragged, restore its selection state to that before the drag.
      if (!tableRowAlreadySelected) {
        tableRowView.selected = NO;
        [tableRowView setNeedsDisplay:YES];
      }

      if ([tableRowView endDrawingForDragAndDrop]) {
        [tableRowView setNeedsDisplay:YES];
      }

      // Restore the previous size of the column view.
      columnView.bounds = previousBounds;
    }

    CGContextEndTransparencyLayer(ctx);
    [image unlockFocus];
  }

  // Lastly, we offset this image so it's 10pts from the pointer so it's a lot easier to visualize where the layers will be dropped.
  *dragImageOffset = CGPointMake(floor(image.size.width / 2.0) - 10.0, floor(-image.size.height / 2.0) + 10.0);

  return image;
}

- (void)expandItem:(id)item
  expandingParentsRecursively:(BOOL)expandingParentsRecursively
                  parentBlock:(nullable DEOutlineViewParentForItemBlock)parentBlock
{
  // If there's now row for this item our data source is probably in-flight with updating, so skip this call.
  if ([self rowForItem:item] == NSNotFound) {
    return;
  }

  if (!expandingParentsRecursively) {
    [self expandItem:item];
    return;
  }

  /**
   In order to show the item selected, we need to expand all its parents.
   Sadly, NSOutlineView doesn't support automatically expanding all parents, so we need to manually build up a list and expand them in the reverse order.
   The reverse ordering is needed because if a group is collapsed inside a collapsed parent, that group can't be expanded without first expanding the parent.
   */
  NSMutableArray *parentsToExpand = [NSMutableArray array];
  id parent = (parentBlock ? parentBlock(item) : [self parentForItem:item]);
  while ((parent != nil) && (![self isItemExpanded:parent])) {
    [parentsToExpand insertObject:parent atIndex:0];
    parent = (parentBlock ? parentBlock(parent) : [self parentForItem:parent]);
  }

  [parentsToExpand enumerateObjectsUsingBlock:^(id parent_, NSUInteger idx, BOOL *stop) {
    [self expandItem:parent_];
  }];

  [self expandItem:item];
}

- (BOOL)shouldCollapseAutoExpandedItemsForDeposited:(BOOL)deposited
{
  // According to docs, this is called right after [outlineView:acceptDrop:item:childIndex:]
  // By default, the target of a drag-and-drop operation will auto expand unless this is overridden
  // Returning YES overrides the default behavior and prevents auto-expansion
  return YES;
}

- (void)redrawSelectedRowIndexes
{
  // NB: This will force both the row to redraw (as well as the selection view behind it, which is what the background color invalidates, i.e. updating the color based on emphasized state).
  [self.selectedRowIndexes enumerateIndexesUsingBlock:^(NSUInteger index, BOOL *stop) {
    NSTableRowView *rowView = [self rowViewAtRow:index makeIfNecessary:NO];
    [rowView setNeedsDisplay:YES];

    // AppKit does pointer comparison to ignore background color setting, so we need to set it to something and then set it back.
    rowView.backgroundColor = [NSColor blackColor];
    rowView.backgroundColor = self.backgroundColor;
  }];
}

- (void)ignoringCallbacksForSelectionChange:(nonnull dispatch_block_t)block
{
  [CATransaction begin];
  [CATransaction setValue:@YES forKey:kIgnoreDelegateCallbacksForSelectionChange];
  block();
  [CATransaction commit];
}

#pragma mark - Mouse Handling

- (NSEvent *)_eventWithCommandModifier:(NSEvent *)originalEvent
{
  CGEventRef cgEvent = [originalEvent CGEvent];
  if (!cgEvent) {
    return nil; // Cannot proceed without a CGEvent.
  }
  CGEventRef cgEventCopy = CGEventCreateCopy(cgEvent);
  CGEventFlags originalFlags = CGEventGetFlags(cgEventCopy);
  CGEventFlags newFlags = originalFlags | kCGEventFlagMaskCommand;
  CGEventSetFlags(cgEventCopy, newFlags);
  NSEvent *newEvent = [NSEvent eventWithCGEvent:cgEventCopy];
  CFRelease(cgEventCopy);
  return newEvent;
}

- (void)mouseDown:(NSEvent *)event
{
  // NB: Intercept any mouse down events and notify the delegate / post notifications if needed before calling super.
  CGPoint localPoint = [self convertPoint:[event locationInWindow] fromView:nil];
  NSInteger clickedRowIndex = [self rowAtPoint:localPoint];

  const NSEventModifierFlags selectionModifiers =
    NSEventModifierFlagCommand | NSEventModifierFlagShift | NSEventModifierFlagControl;
  const BOOL isDisclosureClick =
    clickedRowIndex >= 0 && CGRectContainsPoint([self frameOfOutlineCellAtRow:clickedRowIndex], localPoint);
  const BOOL isClickedRowInMultiSelection =
    [self.selectedRowIndexes containsIndex:clickedRowIndex] && self.selectedRowIndexes.count > 1;
  const BOOL shouldHandleSelectionOnMouseDown = _selectsRowsOnMouseDown && !_alwaysExpandSelection &&
    clickedRowIndex >= 0 && !(event.modifierFlags & selectionModifiers) && !isDisclosureClick &&
    !isClickedRowInMultiSelection;

  if (shouldHandleSelectionOnMouseDown) {
    _mouseDownSelectionIndexes = [NSIndexSet indexSetWithIndex:clickedRowIndex];
    if ([self.selectedRowIndexes isEqualToIndexSet:_mouseDownSelectionIndexes]) {
      [[NSNotificationCenter defaultCenter] postNotificationName:NSOutlineViewSelectionDidChangeNotification
                                                          object:self];
    } else {
      [self selectRowIndexes:_mouseDownSelectionIndexes byExtendingSelection:NO];
    }
  } else {
    [[NSNotificationCenter defaultCenter] postNotificationName:NSOutlineViewSelectionDidChangeNotification object:self];
  }

  if (clickedRowIndex > -1) {
    if ([self.delegate respondsToSelector:@selector(outlineView:didSelectRowAtIndex:)]) {
      [self.delegate outlineView:self didSelectRowAtIndex:clickedRowIndex];
    }
  }

  // Fake that we're holding command here
  if (_alwaysExpandSelection) {
    [super mouseDown:[self _eventWithCommandModifier:event]];
  } else {
    [super mouseDown:event];
  }
  _mouseDownSelectionIndexes = nil;
}

- (void)selectRowIndexes:(NSIndexSet *)indexes byExtendingSelection:(BOOL)extend
{
  if (_mouseDownSelectionIndexes) {
    [super selectRowIndexes:_mouseDownSelectionIndexes byExtendingSelection:NO];
    return;
  }
  [super selectRowIndexes:indexes byExtendingSelection:extend];
}

#pragma mark - Keyboard Handling

- (void)keyDown:(NSEvent *)event
{
  if ([self.delegate respondsToSelector:@selector(outlineView:keyDown:)] &&
      [self.delegate outlineView:self keyDown:event]) {
    // Delegate consumed key event.
  } else if ([event keyCode] == kVK_Delete) {
    [NSApp sendAction:@selector(delete:) to:nil from:self];
  } else {
    [super keyDown:event];
  }
}

#pragma mark - Data Source

- (NSMenu *)menuForEvent:(NSEvent *)event
{
  return [_menuDataSource menuForEvent:event];
}

@end
