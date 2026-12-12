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

#import "DESplitViewSpacerToolbarItem.h"

#import <DEView/DEView.h>
#import <Utils/DSetterDefines.h>

@implementation DESplitViewSpacerToolbarItem {
  DEView *_itemView;
}

- (NSView *)view
{
  if (!_itemView) {
    _itemView = [DEView new];
    // Allows us to drag the window in the empty space
    _itemView.userInteractionEnabled = NO;
  }
  return _itemView;
}

- (NSString *)label
{
  return @"";
}

- (NSString *)paletteLabel
{
  return @"";
}

- (void)setSplitViewDividerPosition:(CGFloat)splitViewDividerPosition
{
  DSetterReturnIfSameValue(_splitViewDividerPosition, splitViewDividerPosition);
  _splitViewDividerPosition = splitViewDividerPosition;
  [self updateSize];
}

- (void)setXOffset:(CGFloat)xOffset
{
  DSetterReturnIfSameValue(_xOffset, xOffset);
  _xOffset = xOffset;
  [self updateSize];
}

- (CGSize)_dividerSize
{
  return CGSizeMake(MAX(0, _splitViewDividerPosition - _xOffset), 0);
}

- (void)updateSize
{
  // Tell our item to update itself (we have to call setMinSize/setMaxSize or macOS won't update the toolbar)
  [self setMinSize:self._dividerSize];
  [self setMaxSize:self._dividerSize];
}

- (NSSize)minSize
{
  return self._dividerSize;
}

- (NSSize)maxSize
{
  return self._dividerSize;
}

@end
