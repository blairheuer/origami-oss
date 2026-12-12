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

#import "DETableStylePickerControllerView.h"

#import <DEView/DEView.h>
#import <OrigamiStyles/NSColor+DEColors.h>

#import "DEInspectorColorPalette.h"
#import "DETableStylePickerController.h"

using namespace diamond::inspector;

#define FIELD_MARGINS 6.0

@implementation DETableStylePickerControllerView {
  DEView *_filterBackground;
  NSImageView *_searchIconView;
}

- (instancetype)initWithFrame:(NSRect)frameRect
{
  self = [super initWithFrame:frameRect];
  if (!self) {
    return nil;
  }

  _scrollView = [[NSScrollView alloc] initWithFrame:self.bounds];
  _scrollView.autoresizingMask = (NSViewWidthSizable | NSViewHeightSizable);
  _scrollView.hasVerticalScroller = YES;
  [self addSubview:_scrollView];

  _filterBackground = [DEView new];
  _filterBackground.backgroundColor = palette::tableControlBackground();
  _filterBackground.layer.cornerRadius = 3;
  [self addSubview:_filterBackground];

  NSImage *const searchImage = [NSImage imageWithSystemSymbolName:@"magnifyingglass"
                                         accessibilityDescription:@"Search Text Styles."];

  _searchIconView = [NSImageView new];
  _searchIconView.image = searchImage;
  _searchIconView.contentTintColor = [NSColor deLayerSearchIcon];

  [_filterBackground addSubview:_searchIconView];

  _filterField = [[NSTextField alloc] initWithFrame:CGRectZero];
  [_filterField setPlaceholderString:NSLocalizedString(@"Search", @"Placeholder text in a search field")];
  _filterField.bezeled = NO;
  _filterField.bordered = NO;
  _filterField.drawsBackground = NO;
  _filterField.focusRingType = NSFocusRingTypeNone;
  [_filterBackground addSubview:_filterField];

  return self;
}

- (void)layout
{
  [super layout];

  CGFloat fieldHeight = [_filterField sizeThatFits:self.bounds.size].height;
  _filterBackground.frame = CGRectMake(DETableStylePickerStandardPadding / 2,
                                       DETableStylePickerStandardPadding / 2,
                                       self.bounds.size.width - DETableStylePickerStandardPadding,
                                       fieldHeight + FIELD_MARGINS * 2);

  NSSize iconSize = _searchIconView.image.size;
  _searchIconView.frame =
    CGRectMake(0, (_filterBackground.frame.size.height - iconSize.height) / 2, iconSize.width, iconSize.height);

  _filterField.frame = CGRectMake(CGRectGetMaxX(_searchIconView.frame),
                                  FIELD_MARGINS,
                                  _filterBackground.bounds.size.width - FIELD_MARGINS * 2,
                                  fieldHeight);

  CGFloat filterBottom = CGRectGetMaxY(_filterBackground.frame) + DETableStylePickerStandardPadding / 2;

  _scrollView.frame =
    CGRectMake(0, filterBottom, self.bounds.size.width, MAX(0, self.bounds.size.height - filterBottom));
}

- (void)growScrollViewToHeight:(CGFloat)height
{
  NSRect scrollFrame = _scrollView.frame;
  scrollFrame.size.height = height;

  NSRect ourFrame = self.frame;
  ourFrame.size.height = CGRectGetMaxY(scrollFrame);
  self.frame = ourFrame;
}

@end
