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

#import "DYPushButton.h"

NS_ASSUME_NONNULL_BEGIN

@implementation DYPushButton

- (instancetype)init
{
  self = [super init];
  if (!self) {
    return nil;
  }

  self.bezelStyle = NSBezelStyleRounded;
  return self;
}

- (CGSize)autoSize:(CGSize)availableSize
{
  return [self fittingSize];
}

- (BOOL)hasFixedSize
{
  return NO;
}

@end

DYNode *DYPushButtonAdjustNode(DYNode *const node)
{
  if (@available(macOS 26.0, *)) {
  } else {
    // HACK: This is weird but all Push buttons come with some weird invisible spacing of 6.
    // so we need to add this negative margin to have it perfectly aligned.
    // You can see this in Xcode Interface Builder too (how you need to account for the "6 pts").
    node.margins = [DYEdgeInsets Right:kDYPushButtonAdjustmentMarginValue];
  }
  return node;
}

NS_ASSUME_NONNULL_END
