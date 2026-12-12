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

#import "DEPerformanceGaugeView.h"

#import <QuartzCore/QuartzCore.h>

#import <Common/DPlatformDefines.h>
#import <Utils/DSetterDefines.h>
#import <ViewUtils/DEGraphicsUtils.h>

#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wswitch-default"

#import <diamond/foundation/dmath.h>
#import <diamond/foundation/easing_functions.h>

#pragma clang diagnostic pop

NS_ASSUME_NONNULL_BEGIN

static const NSUInteger kDEBarHeight = 16.;

@implementation DEPerformanceGaugeView

- (instancetype)initWithFrame:(NSRect)frameRect
{
  self = [super initWithFrame:frameRect];
  if (self) {
    _percent = 0.;
  }
  return self;
}

- (void)setPercent:(CGFloat)percent
{
  // Clamp to [0, 1].
  percent = MAX(MIN(1., percent), 0.);

  DSetterReturnIfSameValue(_percent, percent);

  _percent = percent;

  [self setNeedsDisplay];
}

+ (BOOL)shouldShowWithPercent:(CGFloat)percent
{
  return percent > 0.01;
}

- (void)drawRect:(NSRect)dirtyRect
{
  [super drawRect:dirtyRect];

  const CGFloat dim = self.bounds.size.width;

  // Draw background circle (note we do not have to clear the rect as this always covers all).
  const NSRect rect = DEEdgeInsetsInsetRect(self.bounds, DEEdgeInsetsMakeWithSameInset(0.5));
  NSBezierPath *backgroundCircle = [NSBezierPath bezierPathWithOvalInRect:rect];
  [[NSColor blackColor] setFill];
  [backgroundCircle fill];

  // Draw progress circle
  const CGFloat angleAdjust = -90.; // To start at the top
  NSBezierPath *strokeArc = [NSBezierPath bezierPath];
  [strokeArc appendBezierPathWithArcWithCenter:NSMakePoint(dim / 2., dim / 2.)
                                        radius:(dim / 4.)
                                    startAngle:angleAdjust
                                      endAngle:(_percent * 360. + angleAdjust)
                                     clockwise:NO];
  [self.strokeColor setStroke];
  [strokeArc setLineWidth:(dim / 2.)];
  [strokeArc stroke];

  // Draw ring around the outside
  [[NSColor blackColor] setStroke];
  [backgroundCircle setLineWidth:1.];
  [backgroundCircle stroke];
}

- (NSColor *)strokeColor
{
  // We color the gauge based on the performance percent and will blend
  // between the colors below to provide a gradient.
  static NSArray<NSColor *> *colors;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    colors = @[
      // Note: We start at yellow instead of green because anything above
      // zero is not really performant and shouldn't show as a good color.
      [NSColor yellowColor],
      [NSColor orangeColor],
      [NSColor redColor],
    ];
  });

  const NSUInteger rangeCount = colors.count - 1; // Range between colors
  const CGFloat colorRange = 1. / rangeCount;
  for (NSUInteger colorIdx = 0; colorIdx < rangeCount; ++colorIdx) {
    const CGFloat bottomOfRange = (CGFloat)colorIdx * colorRange;
    if (_percent < bottomOfRange) {
      continue;
    }
    const CGFloat topOfRange = (CGFloat)(colorIdx + 1) * colorRange;
    if (_percent > topOfRange) {
      continue;
    }

    const CGFloat ratio = (_percent - bottomOfRange) / colorRange;
    CGFloat (^blend)(const CGFloat, const CGFloat) = ^(const CGFloat start, const CGFloat end) {
      return start + ratio * (end - start);
    };

    NSColor *const bottomColor = colors[colorIdx];
    NSColor *const upperColor = colors[colorIdx + 1];
    return [NSColor colorWithRed:blend(bottomColor.redComponent, upperColor.redComponent)
                           green:blend(bottomColor.greenComponent, upperColor.greenComponent)
                            blue:blend(bottomColor.blueComponent, upperColor.blueComponent)
                           alpha:blend(bottomColor.alphaComponent, upperColor.alphaComponent)];
  }
  return colors.lastObject; // Shouldn't get here, but just return last color.
}

- (CGSize)intrinsicContentSize
{
  return CGSizeMake(kDEBarHeight, kDEBarHeight);
}

#pragma mark - DYAutoSizableView

- (CGSize)autoSize:(CGSize)availableSize
{
  return self.intrinsicContentSize;
}

- (BOOL)hasFixedSize
{
  return YES;
}

@end

NS_ASSUME_NONNULL_END
