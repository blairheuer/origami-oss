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

#import "DEInspectorLabel.h"

#import <Inspector/DEInspectorColor.h>
#import <Utils/DSetterDefines.h>
#import <ViewUtils/DEGraphicsUtils.h>
#import <ViewUtils/NSTextField+DEAdditions.h>
#import <ViewUtils/NSView+BackingScaleFactor.h>

@implementation DEInspectorLabel {
  NSTextField *_label;
}

- (instancetype)initWithFrame:(CGRect)frame
{
  self = [super initWithFrame:frame];
  if (!self) {
    return nil;
  }
  _label = [[NSTextField alloc] initWithFrame:CGRectZero];
  _label.stringValue = @"";
  _label.editable = NO;
  _label.drawsBackground = NO;
  _label.bordered = NO;
  _label.font = [NSFont systemFontOfSize:11 weight:NSFontWeightRegular];
  _label.textColor = DEInspectorColor(178);
  _label.maximumNumberOfLines = 1;
  _label.lineBreakMode = NSLineBreakByTruncatingTail;
  [self addSubview:_label];
  return self;
}

#pragma mark - Properties

- (BOOL)wantsLayoutOnBackingScaleFactorChange
{
  return YES;
}

- (void)setText:(NSString *)text
{
  DSetterReturnIfEqualObjects(_label.stringValue, text);
  _label.stringValue = text ?: @"";
  [self setNeedsLayout:YES];
}

- (NSString *)text
{
  return _label.stringValue;
}

- (void)setTextColor:(NSColor *)textColor
{
  _label.textColor = textColor;
}

- (NSColor *)textColor
{
  return _label.textColor;
}

- (void)setLineBreakMode:(NSLineBreakMode)lineBreakMode
{
  _label.lineBreakMode = lineBreakMode;
}

- (NSLineBreakMode)lineBreakMode
{
  return _label.lineBreakMode;
}

- (NSTextAlignment)textAlignment
{
  return _label.alignment;
}

- (void)setTextAlignment:(NSTextAlignment)textAlignment
{
  _label.alignment = textAlignment;
}

#pragma mark - Layout & Display

- (const origami::ui::core::SizeConstraints)sizeConstraints
{
  return {.width = {44, INFINITY}, .height = 20};
}

- (void)layout
{
  [super layout];
  const CGRect bounds = self.bounds;
  const CGFloat scale = self.de_backingScaleFactor;
  const CGSize size = [_label de_sizeThatFits:bounds.size];
  _label.frame = {
    .origin = {.x = CGRectGetMinX(bounds), .y = roundToPixelGrid(CGRectGetMidY(bounds) - (size.height / 2), scale)},
    .size = {.width = CGRectGetWidth(bounds), .height = size.height}};
}

@end
