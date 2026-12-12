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

#import "DEOutlineRowView.h"

#import <EngineTypeAdapter/CGPathFromPath.h>
#import <OrigamiStyles/NSColor+DEColors.h>
#import <diamond/foundation/ShapePaths.h>

@implementation DEOutlineRowView

- (instancetype)initWithFrame:(NSRect)frameRect
{
  self = [super initWithFrame:frameRect];
  if (!self) {
    return nil;
  }

  self.wantsLayer = YES;
  [self.layer setOpaque:NO];
  self.layer.backgroundColor = [NSColor clearColor].CGColor;

  return self;
}

- (void)drawBackgroundInRect:(NSRect)dirtyRect
{
  [super drawBackgroundInRect:dirtyRect];

  const BOOL isSelected = self.isSelected;
  [self.rowView setSelected:!isSelected];
  [self.rowView setSelected:isSelected];
}

- (void)drawSelectionInRect:(NSRect)dirtyRect
{
  if (self.isSelected && self.isEmphasized) {
    CGPathRef roundedCornersPath = DEBezierPathForRoundedCornersInRectForRowSelectionState(
      CGRectMake(dirtyRect.origin.x + 4, dirtyRect.origin.y, dirtyRect.size.width - 8.0, dirtyRect.size.height),
      self.isPreviousRowSelected,
      self.isNextRowSelected,
      4.0);
    CGContextRef ctx = [NSGraphicsContext currentContext].CGContext;
    CGContextAddPath(ctx, roundedCornersPath);
    [NSColor.fbeAccentColor setFill];
    CGContextFillPath(ctx);
    CGPathRelease(roundedCornersPath);
  }

  // Force it to redraw regardless of selection state.
  const BOOL isSelected = self.isSelected;
  [self.rowView setSelected:!isSelected];
  [self.rowView setSelected:isSelected];
}

- (void)drawDraggingDestinationFeedbackInRect:(NSRect)dirtyRect
{
  CGPathRef roundedCornersPath =
    DEBezierPathForRoundedCornersInRectForRowSelectionState(CGRectInset(dirtyRect, 2.0, 2.0), NO, NO, 4.0);
  CGContextRef ctx = [NSGraphicsContext currentContext].CGContext;
  CGContextSetLineWidth(ctx, 3.0);
  CGContextAddPath(ctx, roundedCornersPath);
  [[NSColor fbeAccentColor] setStroke];
  CGContextStrokePath(ctx);
  CGPathRelease(roundedCornersPath);
}

- (NSView<DEOutlineRowViewSubview> *)rowView
{
  if ([self numberOfColumns] == 0) {
    return nil;
  }

  NSView<DEOutlineRowViewSubview> *rowView = [self viewAtColumn:0];
  if (![rowView conformsToProtocol:@protocol(DEOutlineRowViewSubview)]) {
    return nil;
  }

  return rowView;
}

#pragma mark - DEOutlineViewDraggableRowView

- (BOOL)prepareForDrawingForDragAndDrop
{
  [self.rowView setBeingDragged:YES];
  return YES;
}

- (BOOL)endDrawingForDragAndDrop
{
  [self.rowView setBeingDragged:NO];
  return YES;
}

#pragma mark - Overrides

- (BOOL)isEmphasized
{
  return YES;
}

- (BOOL)_needsSelectionBackgroundView
{
  return NO;
}

#pragma mark - Utilities

CGPathRef DEBezierPathForRoundedCornersInRectForRowSelectionState(const CGRect &rect,
                                                                  const BOOL previousRowSelected,
                                                                  const BOOL nextRowSelected,
                                                                  const CGFloat cornerRadius)
{
  CGFloat cornerRadiusMinXMinY = 0.0, cornerRadiusMaxXMinY = 0.0, cornerRadiusMinXMaxY = 0.0,
          cornerRadiusMaxXMaxY = 0.0;

  if (previousRowSelected && nextRowSelected) {
    // Round no corners if inbetween selected cells.
  } else if (nextRowSelected && !previousRowSelected) {
    // Round top corners only if this is the last cell selected.
    cornerRadiusMinXMinY = cornerRadius;
    cornerRadiusMaxXMinY = cornerRadius;
  } else if (!nextRowSelected && previousRowSelected) {
    // Round bottom corners only if this is the last cell selected.
    cornerRadiusMinXMaxY = cornerRadius;
    cornerRadiusMaxXMaxY = cornerRadius;
  } else {
    // Round all four if this is the only cell selected.
    cornerRadiusMinXMinY = cornerRadius;
    cornerRadiusMaxXMinY = cornerRadius;
    cornerRadiusMinXMaxY = cornerRadius;
    cornerRadiusMaxXMaxY = cornerRadius;
  }

  const auto rectangle =
    diamond::engine::deRectangleMake(rect.origin.x, rect.origin.y, rect.size.width, rect.size.height);

  auto enginePath = diamond::engine::ShapePathForRectangle(
    rectangle, {cornerRadiusMinXMinY, cornerRadiusMaxXMinY, cornerRadiusMinXMaxY, cornerRadiusMaxXMaxY}, 0);

  return diamond::renderer::CGPathFromPath(enginePath);
}

@end
