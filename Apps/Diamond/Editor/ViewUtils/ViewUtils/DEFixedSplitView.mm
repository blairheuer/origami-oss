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

#import "DEFixedSplitView.h"

#import <DEReportObjC/DEReportObjC.h>
#import <Utils/DSetterDefines.h>

@implementation DEFixedSplitView {
  // Used to calculate the origin of the _primaryView. Can be X or Y position for Horizontal and Vertical split direction respectively.
  CGFloat _origin;
}

- (void)setOrientation:(DEFixedSplitViewOrientation)orientation
{
  DSetterReturnIfSameValue(_orientation, orientation);
  _orientation = orientation;
  [self setNeedsLayout];
}

- (void)setPrimaryView:(NSView *)primaryView
{
  DSetterReturnIfEqualPointers_DOES_NOT_CHECK_OBJECT_EQUALITY_AND_SHOULD_RARELY_BE_USED(_primaryView, primaryView);
  _primaryView = primaryView;
  [self setNeedsLayout];
}

- (void)setAccessoryView:(NSView *)accessoryView
{
  DSetterReturnIfEqualPointers_DOES_NOT_CHECK_OBJECT_EQUALITY_AND_SHOULD_RARELY_BE_USED(_accessoryView, accessoryView);
  _accessoryView = accessoryView;
  [self setNeedsLayout];
}

- (void)setAccessoryViewVisible:(BOOL)accessoryViewVisible
{
  DSetterReturnIfSameValue(_accessoryViewVisible, accessoryViewVisible);
  _accessoryViewVisible = accessoryViewVisible;
  [self setNeedsLayout];
}

- (void)setHeaderView:(NSView *)headerView
{
  DSetterReturnIfEqualPointers_DOES_NOT_CHECK_OBJECT_EQUALITY_AND_SHOULD_RARELY_BE_USED(_headerView, headerView);
  _headerView = headerView;
  [self setNeedsLayout];
}

- (void)setHeaderViewVisible:(BOOL)headerViewVisible
{
  DSetterReturnIfSameValue(_headerViewVisible, headerViewVisible);
  _headerViewVisible = headerViewVisible;
  [self setNeedsLayout];
}

- (void)setHeaderViewHeight:(CGFloat)headerViewHeight
{
  DSetterReturnIfSameValue(_headerViewHeight, headerViewHeight);
  _headerViewHeight = headerViewHeight;
  [self setNeedsLayout];
}

- (void)layout
{
  [super layout];

  // Update our visibility of the each acompanying view
  _accessoryView.hidden = !_accessoryViewVisible;
  _headerView.hidden = !_headerViewVisible;

  _origin = 0;

  switch (_orientation) {
    // Left accessory
    case DEFixedSplitViewOrientationHorizontalLeftAccessory: {
      CGFloat remainingSpace = self.bounds.size.width;
      if (_headerViewVisible) {
        remainingSpace = [self makeHeaderViewWithRemainingSpace:remainingSpace];
      }

      if (_accessoryViewVisible) {
        _accessoryView.frame = CGRectMake(_origin, 0, _accessoryViewSize, self.bounds.size.height);
        _origin += _accessoryViewSize;
        remainingSpace -= _accessoryViewSize;
      }
      _origin = self.bounds.size.width - remainingSpace;
      _primaryView.frame = CGRectMake(_origin, 0, remainingSpace, self.bounds.size.height);
      break;
    }

    // Right accessory
    case DEFixedSplitViewOrientationHorizontalRightAccessory: {
      CGFloat remainingSpace = self.bounds.size.width;
      if (_headerViewVisible) {
        remainingSpace = [self makeHeaderViewWithRemainingSpace:remainingSpace];
      }

      if (_accessoryViewVisible) {
        _accessoryView.frame =
          CGRectMake(self.bounds.size.width - _accessoryViewSize, 0, _accessoryViewSize, self.bounds.size.height);
        remainingSpace -= _accessoryViewSize;
      }
      _primaryView.frame = CGRectMake(_origin, 0, remainingSpace, self.bounds.size.height);
      break;
    }

    // Top accessory
    case DEFixedSplitViewOrientationVerticalTopAccessory: {
      CGFloat remainingSpace = self.bounds.size.height;
      if (_headerViewVisible) {
        remainingSpace = [self makeHeaderViewWithRemainingSpace:remainingSpace];
      }

      if (_accessoryViewVisible) {
        _accessoryView.frame = CGRectMake(0, _origin, self.bounds.size.width, _accessoryViewSize);
        remainingSpace -= _accessoryViewSize;
      }
      _origin = self.bounds.size.height - remainingSpace;
      _primaryView.frame = CGRectMake(0, _origin, self.bounds.size.width, remainingSpace);
      break;
    }

    // Bottom accessory
    case DEFixedSplitViewOrientationVerticalBottomAccessory: {
      CGFloat remainingSpace = self.bounds.size.height;
      if (_headerViewVisible) {
        remainingSpace = [self makeHeaderViewWithRemainingSpace:remainingSpace];
      }

      if (_accessoryViewVisible) {
        _accessoryView.frame =
          CGRectMake(0, self.bounds.size.height - _accessoryViewSize, self.bounds.size.width, _accessoryViewSize);
        remainingSpace -= _accessoryViewSize;
      }
      _primaryView.frame = CGRectMake(0, _origin, self.bounds.size.width, remainingSpace);
      break;
    }
    default:
      DE_SWITCH_UNEXPECTED_VALUE_REPORT(DEFixedSplitViewOrientation, _orientation);
      break;
  }
}

- (CGFloat)makeHeaderViewWithRemainingSpace:(CGFloat)remainingSpace
{
  _headerView.frame = CGRectMake(0, 0, self.bounds.size.width, _headerViewHeight);
  remainingSpace -= _headerViewHeight;
  return remainingSpace;
}

@end
