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

#import <CoreGraphics/CoreGraphics.h>
#import <Foundation/Foundation.h>

/**
 Declarative API for defining how a UI element can grow/fit within a constrained size.
 This API is older and was originally introduced for the inspector. DYLayout should be
 used for future layout/sizing cases.

 E.g.:

 - (const SizeConstraints)sizeConstraints
 {
   return {
     .width = {10, INFINITY}, // Min 10, no max
     .height = 22 // Fixed height
   };
 }

 */
namespace origami::ui::core {
struct SizeRange {
  SizeRange(CGFloat fixed)
    : min(fixed)
    , max(fixed)
  {
  }

  SizeRange(CGFloat min, CGFloat max)
    : min(min)
    , max(max)
  {
  }

  CGFloat resolve(CGFloat constraint) const
  {
    return MAX(MIN(max, constraint), min);
  }

  BOOL isFixed() const
  {
    return min == max;
  }

  CGFloat min = 0.0;
  CGFloat max = 0.0;
};

struct SizeConstraints {
  SizeRange width;
  SizeRange height;

  CGSize resolve(const CGSize &size) const
  {
    return {.width = width.resolve(size.width), .height = height.resolve(size.height)};
  }
};
} // namespace origami::ui::core

/**
 Controls in the Inspector need to conform to this protocol to define:
 1. how they grow/shrink as the width of the inspector changes
 2. their preferred heights.
 */
@protocol DEUIWithSizeConstraints <NSObject>

- (const origami::ui::core::SizeConstraints)sizeConstraints;

@end
