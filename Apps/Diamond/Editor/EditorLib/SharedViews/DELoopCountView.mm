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

#import "DELoopCountView.h"

#include <algorithm>

#import <OrigamiStyles/NSColor+DEColors.h>
#import <Utils/DSetterDefines.h>

NS_ASSUME_NONNULL_BEGIN

static const CGFloat kDELoopCountViewHeight = 16.;

// Note: The field has padding inside of it automatically, this is additional padding around it.
static const CGFloat kDELoopCountViewHorizontalPadding = 4.;
static const CGFloat kDELoopCountViewVerticalPadding = 1.;

@implementation DELoopCountView {
  NSTextField *_label;
}

- (instancetype)initWithFrame:(NSRect)frameRect
{
  self = [super initWithFrame:frameRect];
  if (self) {
    [self _setup];
    [self setLoopCount:1];
  }
  return self;
}

- (void)_setup
{
  self.wantsLayer = YES;
  self.layer.backgroundColor = [NSColor deLoopIndicatorBackgroundColor].CGColor;
  self.layer.borderWidth = 0.5;
  self.layer.borderColor = [NSColor deLoopIndicatorBorderColor].CGColor;

  _label = [NSTextField new];
  _label.maximumNumberOfLines = 1;
  _label.font = [NSFont monospacedSystemFontOfSize:11. weight:NSFontWeightLight];
  _label.textColor = [NSColor whiteColor];
  _label.drawsBackground = NO;
  _label.bezeled = NO;
  _label.selectable = NO;
  _label.editable = NO;
  [self addSubview:_label];

  [self _updateForCurrentLoopCount];
}

- (void)setLoopCount:(NSUInteger)loopCount
{
  DSetterReturnIfSameValue(_loopCount, loopCount);

  _loopCount = loopCount;

  _label.stringValue = [NSString stringWithFormat:@"%lu", _loopCount];

  [self _updateForCurrentLoopCount];
}

- (CGSize)intrinsicContentSize
{
  // Just return our actual size as we will have been sized to fit.
  return self.frame.size;
}

- (void)_updateForCurrentLoopCount
{
  // Size and position the text label
  auto labelSize =
    [_label sizeThatFits:NSMakeSize(CGFLOAT_MAX, kDELoopCountViewHeight - 2 * kDELoopCountViewVerticalPadding)];
  labelSize = (CGSize) {ceil(labelSize.width), ceil(labelSize.height)};

  _label.frame = (CGRect) {
    .origin =
      (CGPoint) {
        .x = kDELoopCountViewHorizontalPadding,
        .y = kDELoopCountViewVerticalPadding,
      },
    .size = labelSize,
  };

  // Size to fit the text label with desired extra padding.
  [self setFrameSize:(CGSize) {
                       .width = labelSize.width + 2 * kDELoopCountViewHorizontalPadding,
                       .height = labelSize.height + 2 * kDELoopCountViewVerticalPadding,
                     }];

  // Set the corner radius to make the sides circular.
  self.layer.cornerRadius = self.frame.size.height / 2;

  [self setNeedsLayout];
}

#pragma mark -  DYAutoSizableView

- (CGSize)autoSize:(CGSize)availableSize
{
  return self.intrinsicContentSize;
}

- (BOOL)hasFixedSize
{
  return NO;
}

@end

NS_ASSUME_NONNULL_END
