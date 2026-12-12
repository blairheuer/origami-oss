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

#import "DEInspectorRowContentDefaultLayout.h"

#import <Utils/NSArray+DAdditions.h>
#import <ViewUtils/DEGraphicsUtils.h>

@implementation DEInspectorRowContentDefaultLayout

@synthesize mainViews = _mainViews;
@synthesize buttonViews = _buttonViews;
@synthesize padding = _padding;

- (CGFloat)rowHeight
{
  // For this type of layout with only one row, the full rowHeight is equal to componentHeight.
  return self.componentHeight;
}

- (CGFloat)componentHeight
{
  // Start with the minimum size available.
  CGFloat height = 16;
  for (NSView<DEUIWithSizeConstraints> *view in _mainViews) {
    origami::ui::core::SizeConstraints constraints = [view sizeConstraints];
    height = MAX(height, constraints.height.resolve(0));
  }
  return height;
}

- (void)layoutOnRect:(CGRect)rect scale:(CGFloat)scale
{
  const auto allSubviews = [_mainViews arrayByAddingObjectsFromArray:_buttonViews];
  const NSUInteger columnCount = allSubviews.count;

  const auto fixedWidthColumns = [allSubviews filter:^BOOL(NSView<DEUIWithSizeConstraints> *current) {
    return current.sizeConstraints.width.isFixed();
  }];

  const auto fixedColumnWidth = [[fixedWidthColumns
         reduce:^id(NSNumber *prev, NSView<DEUIWithSizeConstraints> *current, NSUInteger idx) {
           return @(prev.floatValue + current.sizeConstraints.width.max);
         }
    withInitial:@0] floatValue];

  const NSUInteger fixedColumnCount = fixedWidthColumns.count;
  const NSUInteger flexColumnCount = columnCount - fixedColumnCount;
  const NSUInteger paddingCount = columnCount - 1;

  const CGFloat padding = MAX(_padding, 2);
  const CGFloat paddingBetweenValueContainersAndButtons = 10;
  const CGFloat totalPadding = padding * paddingCount;
  const CGFloat totalWidth = CGRectGetWidth(rect);
  const CGFloat habitableWidth =
    totalWidth - totalPadding - (paddingBetweenValueContainersAndButtons * _buttonViews.count);

  const CGFloat totalFlexColumnWidth = habitableWidth - fixedColumnWidth;
  const CGFloat flexColumnWidth = floor(totalFlexColumnWidth / flexColumnCount);

  __block CGPoint origin = rect.origin;
  void (^layoutSubviews)(NSView<DEUIWithSizeConstraints> *_Nonnull, NSUInteger, BOOL *_Nonnull) =
    ^(NSView<DEUIWithSizeConstraints> *_Nonnull view, NSUInteger idx, BOOL *_Nonnull stop) {
      origami::ui::core::SizeConstraints constraints = [view sizeConstraints];

      const CGSize size = constraints.resolve({flexColumnWidth, CGRectGetHeight(rect)});

      view.frame = {.origin = {.x = origin.x, .y = roundToPixelGrid(CGRectGetMidY(rect) - (size.height / 2), scale)},
                    .size = CGSizeMake(size.width, size.height)};
      origin.x = CGRectGetMaxX(view.frame) + padding;
    };
  [_mainViews enumerateObjectsUsingBlock:layoutSubviews];
  origin.x += paddingBetweenValueContainersAndButtons -
    padding; // Increase padding between value containers and the buttons section
  [_buttonViews enumerateObjectsUsingBlock:layoutSubviews];
}

@end
