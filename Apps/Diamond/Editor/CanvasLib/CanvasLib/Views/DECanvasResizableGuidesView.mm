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

#import "DECanvasResizableGuidesView.h"

#import <Utils/DSetterDefines.h>

@implementation DECanvasResizableGuidesView

- (instancetype)initWithFrame:(NSRect)frame
{
  self = [super initWithFrame:frame];
  if (self) {
    self.userInteractionEnabled = NO;
  }
  return self;
}

#pragma mark - Setters

- (void)setColor:(NSColor *)color
{
  DSetterReturnIfEqualObjects(color, _color);
  _color = [color copy];
  [self setNeedsDisplay:YES];
}

- (void)setLineWidth:(CGFloat)lineWidth
{
  DSetterReturnIfSameValue(lineWidth, _lineWidth);
  _lineWidth = lineWidth;
  [self setNeedsDisplay:YES];
}

#pragma mark - UI Drawing

- (void)drawRect:(NSRect)dirtyRect
{
  [super drawRect:dirtyRect];

  [[NSColor clearColor] set];
  NSRectFill(dirtyRect);

  NSBezierPath *rectanglePath = [NSBezierPath bezierPathWithRect:self.bounds];
  [self.color setStroke];
  [rectanglePath setLineWidth:self.lineWidth];
  [rectanglePath stroke];
}

@end
