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

#import "DEDisclosureArrowView.h"

#import <DesktopUIUtils/NSImage+Color.h>
#import <OrigamiStyles/NSColor+DEColors.h>
#import <Utils/DSetterDefines.h>
#import <ViewUtils/DELayerUtils.h>

@implementation DEDisclosureArrowView {
  CAShapeLayer *_arrowLayer;
}

- (instancetype)initWithFrame:(NSRect)frameRect
{
  self = [super initWithFrame:frameRect];
  if (!self) {
    return nil;
  }

  self.wantsLayer = YES;

  _arrowLayer = [CAShapeLayer new];

  NSImage *nsImage = [NSImage imageWithSystemSymbolName:@"chevron.down" accessibilityDescription:@"Disclosure button"];
  NSImageSymbolConfiguration *config = [NSImageSymbolConfiguration configurationWithPointSize:9
                                                                                       weight:NSFontWeightBold
                                                                                        scale:NSImageSymbolScaleSmall];
  NSImage *nsImageWithConfig = [nsImage imageWithSymbolConfiguration:config];
  _arrowLayer.contents = nsImageWithConfig;
  _arrowLayer.bounds = CGRectMake(0, 0, 12, 7);
  const CGRect bounds = self.bounds;
  _arrowLayer.position = {bounds.size.width / 2, bounds.size.height / 2};
  _start = M_PI / 2; // Rightwards
  _end = 0; // Downwards

  [_arrowLayer de_disableActions];
  [self.layer addSublayer:_arrowLayer];

  return self;
}

- (void)setProgress:(CGFloat)progress
{
  DSetterReturnIfSameValue(_progress, progress);

  _progress = progress;

  [self setNeedsLayout:YES];
}

- (void)setColor:(NSColor *)color
{
  DSetterReturnIfSameValue(_arrowLayer.fillColor, color.CGColor);

  _arrowLayer.fillColor = color.CGColor;
}

- (void)setPath:(CGPathRef)path
{
  if (CGPathEqualToPath(path, _arrowLayer.path)) {
    return;
  }

  _arrowLayer.path = path;
  _arrowLayer.bounds = CGPathGetBoundingBox(path); // so we rotate around the center

  [self setNeedsLayout:YES];
}

- (void)setStart:(CGFloat)start
{
  DSetterReturnIfSameValue(_start, start);

  _start = start;

  [self setNeedsLayout:YES];
}

- (void)setEnd:(CGFloat)end
{
  DSetterReturnIfSameValue(_end, end);

  _end = end;

  [self setNeedsLayout:YES];
}

- (void)layout
{
  _arrowLayer.position = (CGPoint) {self.bounds.size.width / 2, self.bounds.size.height / 2};
  _arrowLayer.transform = CATransform3DMakeRotation(_start + (_end - _start) * _progress, 0, 0, 1);
  [_arrowLayer.contents lockFocus];
  [[NSColor deChevronHighlighted] set];
  NSRect imageRect = {NSZeroPoint, [_arrowLayer.contents size]};
  NSRectFillUsingOperation(imageRect, NSCompositingOperationSourceIn);
  [_arrowLayer.contents unlockFocus];
}

@end
