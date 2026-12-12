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

#import "DEInspectorShapeView.h"

#import <Inspector/DEInspectorColor.h>

#import "DEStarView.h"

@implementation DEInspectorShapeView {
  DEStarView *_star;
  NSTextField *_label;
}

- (instancetype)initWithFrame:(CGRect)frame
{
  self = [super initWithFrame:frame];
  if (!self) {
    return nil;
  }

  _star = [[DEStarView alloc] initWithFrame:CGRectZero];
  _star.backgroundColor = DEInspectorColor(163);
  _star.borderColor = DEInspectorColor(38);
  [self addSubview:_star];

  _label = [[NSTextField alloc] initWithFrame:CGRectZero];
  _label.editable = NO;
  _label.selectable = NO;
  _label.bordered = NO;
  _label.drawsBackground = NO;
  _label.font = [NSFont systemFontOfSize:11 weight:NSFontWeightRegular];
  _label.textColor = DEInspectorColor(38);
  _label.lineBreakMode = NSLineBreakByTruncatingTail;
  _label.stringValue = @"";
  [self addSubview:_label];

  return self;
}

#pragma mark - Properties

- (void)setTitle:(NSString *)title
{
  _label.stringValue = title ? [title copy] : @"";
  [self setNeedsLayout:YES];
}

- (NSString *)title
{
  return _label.stringValue;
}

- (void)setFillColor:(NSColor *)fillColor
{
  _star.backgroundColor = fillColor;
}

- (NSColor *)fillColor
{
  return _star.backgroundColor;
}

- (void)setBorderColor:(NSColor *)borderColor
{
  _star.borderColor = borderColor;
}

- (NSColor *)borderColor
{
  return _star.borderColor;
}

- (void)setTextColor:(NSColor *)textColor
{
  _label.textColor = textColor;
}

- (NSColor *)textColor
{
  return _label.textColor;
}

#pragma mark - Layout & Display

- (const origami::ui::core::SizeConstraints)sizeConstraints
{
  return {.width = {44, INFINITY}, .height = 22};
}

- (void)layout
{
  [super layout];

  const CGRect bounds = self.bounds;
  const CGSize starSize = {13, 13};
  _star.frame = {
    .origin = {.x = 0, .y = CGRectGetMidY(bounds) - starSize.height / 2},
    .size = starSize,
  };

  const CGSize labelSize = [_label sizeThatFits:CGSizeZero];
  const CGFloat labelX = CGRectGetMaxX(_star.frame) + 4;
  _label.frame = {
    .origin = {.x = labelX, .y = CGRectGetMidY(bounds) - labelSize.height / 2},
    .size = {.width = CGRectGetMaxX(bounds) - labelX, .height = labelSize.height},
  };
}

@end
