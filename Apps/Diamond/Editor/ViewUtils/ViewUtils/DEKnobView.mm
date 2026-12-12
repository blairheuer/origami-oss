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

#import "DEKnobView.h"

#import <QuartzCore/QuartzCore.h>

#import <OrigamiStyles/NSColor+DEColors.h>
#import <ViewUtils/DEGraphicsUtils.h>
#import <ViewUtils/NSView+BackingScaleFactor.h>

#pragma mark - Constants

static const CGSize kDEColorPickerKnobSize = {13., 13.};
static const CGFloat kDEColorPickerKnobInset = 2.;
static const CGFloat kDEColorPickerKnobBorder = 0.5;

static const CGSize kDEColorPickerKnobShadowOffset = {0., 0.};
static const CGFloat kDEColorPickerKnobShadowRadius = 1.0;

NS_ASSUME_NONNULL_BEGIN

@implementation DEKnobView {
  CALayer *_colorLayer;
}

+ (NSSize)defaultPadding
{
  return {
    .width = (kDEColorPickerKnobBorder + fabs(kDEColorPickerKnobShadowOffset.width)),
    .height = (kDEColorPickerKnobBorder + fabs(kDEColorPickerKnobShadowOffset.height)),
  };
}

+ (NSSize)defaultSize
{
  // Default size computes the appropriate padding based on the shadow and border.
  const NSSize padding = [self.class defaultPadding];
  return {
    .width = kDEColorPickerKnobSize.width + padding.width * 2.,
    .height = kDEColorPickerKnobSize.height + padding.height * 2.,
  };
}

+ (void)drawKnob:(NSRect)rect
{
  const NSSize padding = [self.class defaultPadding];
  const NSRect baseRect = {{padding.width, padding.height}, {kDEColorPickerKnobSize}};
  const NSRect innerRect = NSInsetRect(baseRect, kDEColorPickerKnobInset, kDEColorPickerKnobInset);
  NSBezierPath *outterCircle = [NSBezierPath bezierPathWithOvalInRect:baseRect];
  NSBezierPath *innerCircle = [NSBezierPath bezierPathWithOvalInRect:innerRect];

  [outterCircle setWindingRule:NSWindingRuleEvenOdd];
  [outterCircle setLineWidth:kDEColorPickerKnobBorder];
  [outterCircle appendBezierPath:innerCircle];

  NSShadow *shadow = [NSShadow new];
  [shadow setShadowOffset:kDEColorPickerKnobShadowOffset];
  [shadow setShadowBlurRadius:kDEColorPickerKnobShadowRadius];
  [shadow setShadowColor:[NSColor deColorPickerKnobShadow]];
  [shadow set];

  [[NSColor deWashLightest] set];
  [outterCircle fill];
  [[NSColor deColorPickerKnobBorder] set];
  [outterCircle stroke];
}

+ (nullable NSImage *)knobImage
{
  static NSImage *image = nil;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    image = [NSImage imageWithSize:[self.class defaultSize]
                           flipped:NO
                    drawingHandler:^BOOL(NSRect dstRect) {
                      [self.class drawKnob:dstRect];
                      return YES;
                    }];
  });

  return image;
}

+ (instancetype)knobView
{
  DEKnobView *knobView = [[self alloc] initWithFrame:{{0, 0}, [self.class defaultSize]}];
  if (!knobView) {
    return nil;
  }

  const NSSize padding = [self.class defaultPadding];
  const NSRect baseRect = {{padding.width, padding.height}, {kDEColorPickerKnobSize}};
  const NSRect innerRect = NSInsetRect(baseRect, kDEColorPickerKnobInset, kDEColorPickerKnobInset);

  knobView->_colorLayer = [CALayer layer];
  knobView->_colorLayer.cornerRadius = innerRect.size.width / 2.0;
  knobView->_colorLayer.frame = innerRect;
  knobView->_colorLayer.backgroundColor = [NSColor clearColor].CGColor;
  knobView->_colorLayer.borderColor = [NSColor deColorPickerKnobBorder].CGColor;
  knobView->_colorLayer.borderWidth = kDEColorPickerKnobBorder;

  knobView.wantsLayer = YES;

  [knobView setImage:[self.class knobImage]];
  [knobView.layer addSublayer:knobView->_colorLayer];

  return knobView;
}

- (void)setCenterPosition:(NSPoint)point
{
  const NSSize size = [self.class defaultSize];
  const NSRect bounds = self.bounds;
  const CGFloat screenScale = self.de_backingScaleFactor;

  self.frame = roundRectToPixelGrid({{point.x - NSMidX(bounds), point.y - NSMidY(bounds)}, size}, screenScale);
}

- (void)setColor:(NSColor *)color
{
  _colorLayer.backgroundColor = color.CGColor;
}

@end

NS_ASSUME_NONNULL_END
