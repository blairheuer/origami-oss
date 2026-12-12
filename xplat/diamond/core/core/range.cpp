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

#include "range.h"

#include <algorithm>

namespace diamond {
bool Range::operator==(const Range& other) const {
  return location == other.location && length == other.length;
}

bool Range::isEmpty() const {
  return length == 0;
}

bool Range::locationLiesInRange(unsigned long loc) const {
  return loc - location < length;
}

unsigned long Range::maxRange() const {
  return length > 0 ? location + length : 0;
}

bool Range::intersects(const Range& other) const {
  Range tmp = intersectionRange(*this, other);
  return tmp.length > 0;
}

#pragma mark - Utility methods

Range intersectionRange(const Range& r1, const Range& r2) {
  unsigned long max1 = r1.maxRange();
  unsigned long max2 = r2.maxRange();
  unsigned long minMax = std::min(max1, max2);
  if (r2.location <= r1.location && r1.location < max2) {
    return {r1.location, minMax - r1.location};
  } else if (r1.location <= r2.location && r2.location < max1) {
    return {r2.location, minMax - r2.location};
  }
  return {};
}

Range leftOuterRange(const Range& r1, const Range& r2) {
  unsigned long max1 = r1.maxRange();
  unsigned long max2 = r2.maxRange();
  if (r2.location <= r1.location && r1.location < max2) {
    return {r2.location, r1.location - r2.location};
  } else if (r1.location <= r2.location && r2.location < max1) {
    return {r1.location, r2.location - r1.location};
  }
  return {};
}

Range rightOuterRange(const Range& r1, const Range& r2) {
  unsigned long max1 = r1.maxRange();
  unsigned long max2 = r2.maxRange();
  unsigned long minMax = std::min(max1, max2);
  unsigned long maxMax = std::max(max1, max2);
  if (((r2.location <= r1.location && r1.location < max2)) ||
      ((r1.location <= r2.location && r2.location < max1))) {
    return {minMax, maxMax - minMax};
  }
  return {};
}

Range unionRange(const Range& r1, const Range& r2) {
  unsigned long max1 = r1.maxRange();
  unsigned long max2 = r2.maxRange();
  unsigned long maxMax = std::max(max1, max2);
  unsigned long minLocation =
      r1.location < r2.location ? r1.location : r2.location;
  return {minLocation, maxMax - minLocation};
}

Range clipRange(const Range& r1, const unsigned long length) {
  if (length == 0) {
    return {};
  }
  if (r1.isEmpty()) {
    if (r1.location < length) {
      return r1;
    } else {
      return {length - 1, 0};
    }
  }
  return intersectionRange(r1, Range(0, length));
}
} // namespace diamond
