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

#import "DEJErrorView.h"

static const CGFloat kIconSize = 36.0;
static const CGFloat kSpacing = 8.0;

@implementation DEJErrorView {
  NSImageView *_iconView;
  NSTextField *_titleLabel;
  NSTextField *_detailLabel;
}

- (instancetype)initWithFrame:(NSRect)frame
{
  self = [super initWithFrame:frame];
  if (!self) {
    return nil;
  }

  self.hidden = YES;
  self.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;

  // Warning icon
  NSImage *warningImage = [NSImage imageWithSystemSymbolName:@"exclamationmark.triangle"
                                    accessibilityDescription:@"Error"];
  NSImageSymbolConfiguration *config = [NSImageSymbolConfiguration configurationWithPointSize:kIconSize
                                                                                       weight:NSFontWeightRegular];
  warningImage = [warningImage imageWithSymbolConfiguration:config];

  _iconView = [[NSImageView alloc] initWithFrame:NSZeroRect];
  _iconView.image = warningImage;
  _iconView.imageScaling = NSImageScaleProportionallyUpOrDown;
  [_iconView setContentTintColor:[NSColor secondaryLabelColor]];
  [self addSubview:_iconView];

  // Title label
  _titleLabel = [NSTextField labelWithString:@"Invalid JSON"];
  _titleLabel.font = [NSFont boldSystemFontOfSize:14.0];
  _titleLabel.textColor = [NSColor labelColor];
  _titleLabel.alignment = NSTextAlignmentCenter;
  [self addSubview:_titleLabel];

  // Detail label
  _detailLabel = [NSTextField wrappingLabelWithString:@""];
  _detailLabel.font = [NSFont systemFontOfSize:11.0];
  _detailLabel.textColor = [NSColor secondaryLabelColor];
  _detailLabel.alignment = NSTextAlignmentCenter;
  [self addSubview:_detailLabel];

  return self;
}

- (void)layout
{
  [super layout];

  CGFloat width = NSWidth(self.bounds);
  CGFloat centerX = width / 2.0;
  CGFloat centerY = NSHeight(self.bounds) / 2.0;

  CGFloat maxLabelWidth = MIN(width - 40.0, 400.0);

  // Size labels to fit
  [_titleLabel sizeToFit];
  [_detailLabel setPreferredMaxLayoutWidth:maxLabelWidth];
  _detailLabel.frame = NSMakeRect(0, 0, maxLabelWidth, 0);
  [_detailLabel sizeToFit];

  // Total content height
  CGFloat totalHeight = kIconSize + kSpacing + NSHeight(_titleLabel.frame) + kSpacing + NSHeight(_detailLabel.frame);
  CGFloat startY = centerY + totalHeight / 2.0;

  // Icon at top
  startY -= kIconSize;
  _iconView.frame = NSMakeRect(centerX - kIconSize / 2.0, startY, kIconSize, kIconSize);

  // Title below icon
  startY -= kSpacing + NSHeight(_titleLabel.frame);
  _titleLabel.frame = NSMakeRect(
    centerX - NSWidth(_titleLabel.frame) / 2.0, startY, NSWidth(_titleLabel.frame), NSHeight(_titleLabel.frame));

  // Detail below title
  startY -= kSpacing + NSHeight(_detailLabel.frame);
  _detailLabel.frame = NSMakeRect(centerX - maxLabelWidth / 2.0, startY, maxLabelWidth, NSHeight(_detailLabel.frame));
}

#pragma mark - Public

- (void)showError:(NSError *)error
{
  _detailLabel.stringValue = error.localizedDescription ?: @"Unknown error";
  self.hidden = NO;
  [self setNeedsLayout:YES];
}

- (void)hide
{
  self.hidden = YES;
}

@end
