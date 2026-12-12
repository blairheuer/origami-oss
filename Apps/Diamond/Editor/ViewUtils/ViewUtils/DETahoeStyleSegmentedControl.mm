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

#import "DETahoeStyleSegmentedControl.h"

#import <OrigamiStyles/DEColor.h>
#import <OrigamiStyles/NSColor+DEColors.h>
#import <Utils/DESafeAccess.h>

@interface DECustomSegmentCell : NSSegmentedCell
- (void)setAttributedStringValue:(NSAttributedString *)attributedStringValue forSegment:(NSUInteger)segment;
@end
@implementation DECustomSegmentCell {
  NSMutableDictionary<NSNumber *, NSAttributedString *> *_attributedTitles;
}

- (void)setAttributedStringValue:(NSAttributedString *)attributedStringValue forSegment:(NSUInteger)segment
{
  if (!_attributedTitles) {
    _attributedTitles = [NSMutableDictionary new];
  }
  _attributedTitles[@(segment)] = attributedStringValue;
}

- (void)drawWithFrame:(NSRect)cellFrame inView:(NSView *)controlView
{
  NSColor *const backgroundColor = [DEColor backgroundPatchGraph];

  NSColor *const selectionColor = NSColor.deIsDarkMode
    // We slightly darken this color for dark mode so it contrasts better with attributed labels
    ? [NSColor.controlColor blendedColorWithFraction:0.3 ofColor:NSColor.blackColor]
    : NSColor.controlColor;

  // Ok, we draw our segment control from scratch. Here we should draw the border/background and the selected segment
  CGFloat radius = MIN(cellFrame.size.width, cellFrame.size.height) / 2.0;
  NSBezierPath *const pillPath = [NSBezierPath bezierPathWithRoundedRect:cellFrame xRadius:radius yRadius:radius];
  [backgroundColor setFill];
  [pillPath fill];

  // Work out where our selected frame is and draw the selection outline
  CGFloat itemWidth = cellFrame.size.width / self.segmentCount;
  CGRect selectedRect = {{self.selectedSegment * itemWidth, 0}, {itemWidth, cellFrame.size.height}};
  NSBezierPath *const selectedPill = [NSBezierPath bezierPathWithRoundedRect:selectedRect
                                                                     xRadius:radius
                                                                     yRadius:radius];
  selectedPill.lineWidth = 1;
  [[NSColor.shadowColor colorWithAlphaComponent:0.2] setStroke];
  [selectionColor setFill];
  [selectedPill stroke];
  [selectedPill fill];

  // Draw segments
  for (NSUInteger i = 0; i < self.segmentCount; i++) {
    CGRect segmentRect = {{i * itemWidth, 0}, {itemWidth, cellFrame.size.height}};
    [self customDrawSegment:i inFrame:segmentRect withView:self.controlView];
  }
}

- (void)customDrawSegment:(NSInteger)segment inFrame:(NSRect)frame withView:(NSView *)controlView
{
  NSMutableAttributedString *const toRender = [_attributedTitles[@(segment)] mutableCopy];
  [toRender addAttributes:@{NSFontAttributeName : [NSFont systemFontOfSize:13]} range:NSMakeRange(0, toRender.length)];
  CGRect boundingRect = [toRender boundingRectWithSize:frame.size options:0];
  [toRender drawAtPoint:{frame.origin.x + ((frame.size.width / 2) - (boundingRect.size.width / 2)),
                         frame.origin.y + ((frame.size.height / 2) - (boundingRect.size.height / 2))}];
}

@end

@implementation DETahoeStyleSegmentedControl

+ (Class)cellClass
{
  return DECustomSegmentCell.class;
}

- (DECustomSegmentCell *)customCell
{
  return DESafeCastToClass(self.cell, DECustomSegmentCell);
}

- (void)setAttributedStringLabel:(NSAttributedString *)attributedStringValue forSegment:(NSUInteger)segment
{
  [self.customCell setAttributedStringValue:attributedStringValue forSegment:segment];
}

- (void)setFrame:(NSRect)frame
{
  [super setFrame:frame];
  // Update sizes when we change titles to ensure we layout things like tracking areas
  CGFloat segmentWidth = self.bounds.size.width / self.segmentCount;
  for (NSUInteger i = 0; i < self.segmentCount; i++) {
    [self setWidth:segmentWidth forSegment:i];
  }
}

@end
