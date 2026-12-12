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

#import "DEInspectorSlider.h"

#import <Inspector/DEInspectorColor.h>
#import <OrigamiStyles/NSColor+DEColors.h>
#import <ViewUtils/DEGraphicsUtils.h>
#import <ViewUtils/NSView+BackingScaleFactor.h>

#import "DEInspectorColorPalette.h"

using namespace diamond::inspector;
using namespace origami::ui::core;

D_FINAL_CLASS
@interface DEInspectorSliderCell : NSSliderCell

@end

@implementation DEInspectorSliderCell

const CGSize knobSize = {.width = 10, .height = 10};

- (NSRect)knobRectFlipped:(BOOL)flipped
{
  const CGRect barRect = [self barRectFlipped:flipped];
  const CGFloat scale = self.controlView.de_backingScaleFactor;
  return {
    .origin =
      {
        .x = roundToPixelGrid(CGRectGetMinX(barRect) + ((CGRectGetWidth(barRect) - knobSize.width) * self.floatValue),
                              scale),
        .y = roundToPixelGrid(CGRectGetMidY(barRect) - (knobSize.height / 2), scale),
      },
    .size = knobSize,
  };
}

/**
 The knob is smaller than NSSliderCell, so we shrink the track too.
 */
- (NSRect)barRectFlipped:(BOOL)flipped
{
  const CGRect bounds = CGRectInset(self.controlView.bounds, 1, 0);
  const CGFloat scale = self.controlView.de_backingScaleFactor;
  const CGFloat barHeight = 3;
  return {
    .origin =
      {
        .x = CGRectGetMinX(bounds),
        .y = roundToPixelGrid(CGRectGetMidY(bounds) - (barHeight / 2), scale),
      },
    .size =
      {
        .width = CGRectGetWidth(bounds),
        .height = barHeight,
      },
  };
}

- (void)drawKnob:(NSRect)knobRect
{
  NSBezierPath *path = [NSBezierPath bezierPathWithOvalInRect:knobRect];
  path.lineWidth = 1 / self.controlView.de_backingScaleFactor;

  NSShadow *shadow = [NSShadow new];
  shadow.shadowColor = DEInspectorColor(0, 0.15);
  shadow.shadowOffset = CGSizeMake(0, -path.lineWidth);
  shadow.shadowBlurRadius = path.lineWidth;

  NSColor *fillColor = self.highlighted ? DEInspectorColor(242) : [NSColor whiteColor];
  [fillColor setFill];
  [palette::sliderKnobBorder() setStroke];

  [shadow set];
  [path stroke];
  [path fill];
}

- (void)drawBarInside:(NSRect)rect flipped:(BOOL)flipped
{
  NSColor *trackColor = palette::border();
  [trackColor setFill];
  NSBezierPath *track = [NSBezierPath bezierPathWithRoundedRect:rect xRadius:1 yRadius:1];
  [track fill];

  NSColor *fillColor = palette::border(YES);
  [fillColor setFill];
  rect.size.width *= self.floatValue;
  NSBezierPath *fill = [NSBezierPath bezierPathWithRoundedRect:rect xRadius:1 yRadius:1];
  [fill fill];
}

@end

@implementation DEInspectorSlider

- (instancetype)initWithFrame:(CGRect)frame
{
  return [super initWithFrame:frame];
}

+ (Class)cellClass
{
  return [DEInspectorSliderCell class];
}

- (void)mouseDown:(NSEvent *)event
{
  // Make sure that we clear focus on any other inspector ports.
  [event.window makeFirstResponder:nil];

  [super mouseDown:event];
}

#pragma mark - Layout & Display

- (const origami::ui::core::SizeConstraints)sizeConstraints
{
  return {.width = {30, INFINITY}, .height = {[self sizeThatFits:CGSizeZero].height, INFINITY}};
}

@end
