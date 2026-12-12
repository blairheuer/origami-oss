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

#import "DEInspectorRowContent2x2GridLayout.h"

#import <DEReportObjC/DEReportObjC.h>
#import <Utils/NSArray+DAdditions.h>
#import <ViewUtils/DEGraphicsUtils.h>

@implementation DEInspectorRowContent2x2GridLayout

@synthesize mainViews = _mainViews;
@synthesize buttonViews = _buttonViews;
@synthesize padding = _padding;

const CGFloat k2x2GridVerticalPadding = 6;

- (CGFloat)rowHeight
{
  return (self.componentHeight * 2) + k2x2GridVerticalPadding;
}

- (CGFloat)componentHeight
{
  CGFloat height = 0;
  for (NSView<DEUIWithSizeConstraints> *view in _mainViews) {
    origami::ui::core::SizeConstraints constraints = [view sizeConstraints];
    height = MAX(height, constraints.height.resolve(0));
  }
  return height;
}

- (void)layoutOnRect:(CGRect)rect scale:(CGFloat)scale
{
  const NSUInteger columnCount = 2;

  DEReportMustFixIfNot(_mainViews.count == 4, @"We need 4 components for 2x2 grid");

  const NSUInteger paddingCount = columnCount - 1;

  const CGFloat padding = MAX(_padding, 2);
  const CGFloat totalPadding = padding * paddingCount;
  const CGFloat totalWidth = CGRectGetWidth(rect);
  const CGFloat habitableWidth = totalWidth - totalPadding;

  const CGFloat flexColumnWidth = floor(habitableWidth / columnCount);
  const CGFloat componentHeight = self.componentHeight;

  CGPoint starting = rect.origin;
  void (^layoutSubviews)(NSView<DEUIWithSizeConstraints> *_Nonnull, NSUInteger, BOOL *_Nonnull) =
    ^(NSView<DEUIWithSizeConstraints> *_Nonnull view, NSUInteger idx, BOOL *_Nonnull stop) {
      origami::ui::core::SizeConstraints constraints = [view sizeConstraints];

      const CGSize size = constraints.resolve({flexColumnWidth, CGRectGetHeight(rect)});
      view.frame = {.origin =
                      {
                        .x = starting.x + ((idx % 2) * (size.width + padding)),
                        .y = 0 + (floorf(idx / 2) * (componentHeight + k2x2GridVerticalPadding)),
                      },
                    .size = CGSizeMake(size.width, size.height)};
    };
  [_mainViews enumerateObjectsUsingBlock:layoutSubviews];
}

@end
