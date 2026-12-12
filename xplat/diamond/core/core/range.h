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

#pragma once

namespace diamond {
struct Range {
  unsigned long location;
  unsigned long length;

  Range(unsigned long loc = 0, unsigned long len = 0)
      : location(loc), length(len) {}

  bool operator==(const Range& other) const;

  bool locationLiesInRange(unsigned long loc) const;
  bool isEmpty() const;
  unsigned long maxRange() const;
  bool intersects(const Range& other) const;
};

#pragma mark - Utility methods

// Return the intersection between two ranges or an empty range [Range(0,0)] if
// the ranges do not intersect.
Range intersectionRange(const Range& r1, const Range& r2);
// Returns the union between two ranges even when the ranges are not contiguous.
Range unionRange(const Range& r1, const Range& r2);
// In ranges that intersect this returns the right portion that is being left
// out after the intersection.
Range rightOuterRange(const Range& r1, const Range& r2);
// In ranges that intersect this returns the left portion that is being left out
// after the intersection.
Range leftOuterRange(const Range& r1, const Range& r2);
// returns a 0,0 range if the location is out of bounds, otherwise returns a
// range where maxRange() does not exceed the given length.
Range clipRange(const Range& r1, const unsigned long length);
} // namespace diamond
