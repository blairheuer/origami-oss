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

#import "DETableStylePickerSectionHeaderView.h"

#import "DEHairlineBorderView.h"
#import "DEInspectorColorPalette.h"

using namespace diamond::inspector;

#define TITLE_PADDING 12.0

@implementation DETableStylePickerSectionHeaderView {
  NSTextField *_titleField;
  DEHairlineBorderView *_background;
}

- (instancetype)initWithFrame:(NSRect)frameRect
{
  self = [super initWithFrame:frameRect];
  if (!self) {
    return nil;
  }

  self.wantsLayer = YES;
  self.layer.backgroundColor = palette::background().CGColor;

  _background = [[DEHairlineBorderView alloc] initWithFrame:self.bounds];
  _background.borderColor = palette::border();
  [self addSubview:_background];

  _titleField = [[NSTextField alloc] initWithFrame:CGRectZero];
  _titleField.layer.backgroundColor = self.layer.backgroundColor;
  _titleField.bezeled = NO;
  _titleField.bordered = NO;
  _titleField.editable = NO;
  _titleField.drawsBackground = NO;
  _titleField.textColor = palette::lightText();
  _titleField.font = [NSFont systemFontOfSize:13.0 weight:NSFontWeightMedium];

  [self addSubview:_titleField];

  return self;
}

- (void)layout
{
  [super layout];

  const CGRect bounds = self.bounds;

  const CGSize titleFieldSize = [_titleField sizeThatFits:bounds.size];
  _titleField.frame = CGRectMake(TITLE_PADDING,
                                 floor((bounds.size.height - titleFieldSize.height) / 2.0),
                                 titleFieldSize.width,
                                 titleFieldSize.height);

  // Adjust to show the border on top and bottom but out of frame on left and right
  _background.frame = CGRectInset(self.bounds, -1, 1);
}

#pragma mark - Getters / Setters

- (void)setTitle:(NSString *)title
{
  _titleField.stringValue = title;
  [self setNeedsLayout:YES];
}

- (NSString *)title
{
  return _titleField.stringValue;
}

@end
