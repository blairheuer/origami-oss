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

#import "DYAutosizeTextView.h"

#import <optional>

@implementation DYAutosizeTextView {
  std::optional<CGFloat> _minHeight;
}

- (CGSize)autoSize:(CGSize)availableSize
{
  // If there is a min height, we need to set the minSize
  // otherwise it NSTextLayoutManager will just size it based on text
  if (_minHeight.has_value()) {
    self.minSize = {
      .width = availableSize.width,
      .height = _minHeight.value(),
    };
  }

  // We need to adjust available size by how much space is taken up by insets and paddings.
  const CGFloat widthAdjustment = 2 * (self.textContainerInset.width + self.textContainer.lineFragmentPadding);
  const CGFloat heightAdjustment = 2 * self.textContainerInset.height;

  // Compute the size in the adjusted available size.
  const CGSize result = [self.attributedString boundingRectWithSize:{availableSize.width - widthAdjustment,
                                                                     availableSize.height - heightAdjustment}
                                                            options:NSStringDrawingUsesLineFragmentOrigin
                                                            context:nil]
                          .size;

  // Add back in the adjustments to the desired size and round up to integral values.
  CGSize calculatedSize = {
    ceil(result.width + widthAdjustment),
    ceil(result.height + heightAdjustment),
  };

  return {
    calculatedSize.width,
    fmax(_minHeight.value_or(0), calculatedSize.height),
  };
}

- (void)setMinHeight:(CGFloat)minHeight
{
  _minHeight = minHeight;
}

- (void)setFrame:(NSRect)frame
{
  [super setFrame:frame];
  // Update the inner layout manager.
  auto manager = self.textContainer.layoutManager;
  [manager ensureLayoutForTextContainer:self.textContainer];
}

- (BOOL)hasFixedSize
{
  return NO;
}

@end
