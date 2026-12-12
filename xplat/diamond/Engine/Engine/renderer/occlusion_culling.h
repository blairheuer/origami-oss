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

#include <algorithm>
#include <vector>

#include <diamond/foundation/types.h>

namespace diamond::engine::renderer {

// Rectangle using absolute bounds (left, top, right, bottom)
// More efficient for intersection/containment math than (x, y, w, h)
struct BoundsRect {
  Float left;
  Float top;
  Float right;
  Float bottom;

  // Construct from position + size format
  static BoundsRect fromPositionSize(Float x, Float y, Float w, Float h) {
    return {x, y, x + w, y + h};
  }

  Float width() const {
    return right - left;
  }

  Float height() const {
    return bottom - top;
  }

  bool contains(const BoundsRect& other) const {
    return other.left >= left && other.top >= top && other.right <= right &&
        other.bottom <= bottom;
  }

  bool intersects(const BoundsRect& other) const {
    return left < other.right && right > other.left && top < other.bottom &&
        bottom > other.top;
  }
};

// Tracks opaque regions and determines if a target rect is fully occluded.
// Uses a two-phase algorithm:
// - Fast path: O(n) single occluder containment check
// - Slow path: O(m·log(m)) scanline-based multi-occluder coverage
class OcclusionTracker {
 public:
  void clear() {
    occluders_.clear();
  }

  void addOpaqueRegion(const BoundsRect& rect) {
    occluders_.push_back(rect);
  }

  // Check if target is fully covered by accumulated occluders
  bool isFullyOccluded(const BoundsRect& target) const {
    if (occluders_.empty()) {
      return false;
    }

    // Fast path: check if any single occluder fully covers the target
    for (const auto& occluder : occluders_) {
      if (occluder.contains(target)) {
        return true;
      }
    }

    // Slow path: check if multiple occluders together fully cover the target
    return isCoveredByScanlines(target);
  }

  size_t occluderCount() const {
    return occluders_.size();
  }

 private:
  std::vector<BoundsRect> occluders_;

  // Scanline algorithm: divide target into horizontal bands at occluder
  // boundaries. For each band, check if occluders fully cover the horizontal
  // extent.
  // Complexity: O(m·log(m)) where m = number of occluders
  bool isCoveredByScanlines(const BoundsRect& target) const {
    // Collect Y coordinates where occluders start/end within target bounds
    std::vector<Float> yCoords;
    yCoords.push_back(target.top);
    yCoords.push_back(target.bottom);

    for (const auto& occluder : occluders_) {
      if (occluder.bottom > target.top && occluder.top < target.bottom) {
        if (occluder.top > target.top) {
          yCoords.push_back(occluder.top);
        }
        if (occluder.bottom < target.bottom) {
          yCoords.push_back(occluder.bottom);
        }
      }
    }

    std::sort(yCoords.begin(), yCoords.end());
    yCoords.erase(std::unique(yCoords.begin(), yCoords.end()), yCoords.end());

    // Check each horizontal band [yCoords[i], yCoords[i+1])
    for (size_t i = 0; i + 1 < yCoords.size(); ++i) {
      const Float bandTop = yCoords[i];
      const Float bandBottom = yCoords[i + 1];

      // Find all occluders that span this entire band vertically
      std::vector<std::pair<Float, Float>> intervals;
      for (const auto& occluder : occluders_) {
        if (occluder.top <= bandTop && occluder.bottom >= bandBottom) {
          intervals.emplace_back(occluder.left, occluder.right);
        }
      }

      // Check if occluders horizontally cover [target.left, target.right]
      if (!isIntervalFullyCovered(target.left, target.right, intervals)) {
        return false;
      }
    }

    return true;
  }

  // Check if [start, end] is fully covered by a set of intervals
  // Uses sort + sweep algorithm - O(m·log(m))
  static bool isIntervalFullyCovered(
      Float start,
      Float end,
      std::vector<std::pair<Float, Float>>& intervals) {
    if (intervals.empty()) {
      return false;
    }

    std::sort(intervals.begin(), intervals.end());

    // Sweep from left to right, tracking rightmost covered position
    Float covered = start;
    for (const auto& interval : intervals) {
      if (interval.first > covered) {
        return false; // Gap found
      }
      covered = std::max(covered, interval.second);
      if (covered >= end) {
        return true; // Fully covered
      }
    }

    return covered >= end;
  }
};

// Calculate the inscribed rectangle that's fully opaque for a rounded rect.
// Each edge is inset by the maximum of its two corner radii.
// This returns the largest rectangle that is guaranteed to be fully covered
// by the rounded rect (no corner cutouts visible).
//
// Corner radius format: topLeft, topRight, bottomLeft, bottomRight
// Example: For a 100x100 rect with all corners = 10, inscribed = 80x80 centered
inline BoundsRect getInscribedBounds(
    const BoundsRect& bounds,
    Float topLeft,
    Float topRight,
    Float bottomLeft,
    Float bottomRight) {
  // Each edge inset = max of the two corners on that edge
  Float topInset = std::max(topLeft, topRight);
  Float bottomInset = std::max(bottomLeft, bottomRight);
  Float leftInset = std::max(topLeft, bottomLeft);
  Float rightInset = std::max(topRight, bottomRight);

  return BoundsRect{
      bounds.left + leftInset,
      bounds.top + topInset,
      bounds.right - rightInset,
      bounds.bottom - bottomInset};
}

} // namespace diamond::engine::renderer
