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

#include <list>

#include <diamond/foundation/LoopDefs.h>
#include <diamond/foundation/types.h>

namespace diamond::engine {
struct PatchIndexPath;

namespace renderer {
class IntermediateLayer;

/// This is a helper struct to pass around both a list and an iterator pointing
/// to a position in the list. It makes it easier to iterate through the
/// existing IntermediateLayer slice and compare to insert, delete, or skip a
/// layer.
struct IntermediateLayerSlice final {
  explicit IntermediateLayerSlice(std::list<IntermediateLayer>& list);
  ~IntermediateLayerSlice() = default;

  std::list<IntermediateLayer>& list;
  std::list<IntermediateLayer>::iterator iterator;

  /// Whether the next IntermediateLayer matches the specified
  /// PatchID/LoopIndex.
  [[nodiscard]] bool nextLayerMatches(
      const diamond::engine::PatchIndexPath& containerPath,
      const diamond::engine::PatchID patchID,
      const diamond::engine::LoopIndex loopIndex) const;

  /// Skips the specified layer, leaving it as it was before. Call this for
  /// builtin layers. If shouldSetRecursiveChildAddedOrDeletedIfMask is true, we
  /// will call it with the frameNumber if this layer has masked layers. This is
  /// used to make sure that reverseZIndex is applied to masks of sublayers.
  void skipLayerForBuiltin(
      const diamond::engine::PatchIndexPath& containerPath,
      const diamond::engine::PatchID patchID,
      const bool shouldSetRecursiveChildAddedOrDeletedIfMask,
      const diamond::engine::FrameNumber frameNumber);

  /// Skips the specified layer, leaving it as it was before. Call this for
  /// component layers. If shouldSetRecursiveChildAddedOrDeletedIfMask is true,
  /// we will call it with the frameNumber if this layer has masked layers. This
  /// is used to make sure that reverseZIndex is applied to masks of sublayers.
  void skipLayerForComponent(
      const diamond::engine::PatchIndexPath& containerPath,
      const diamond::engine::PatchID patchID,
      const bool shouldSetRecursiveChildAddedOrDeletedIfMask,
      const diamond::engine::FrameNumber frameNumber);

  /// Removes any remaining loops of the specified layer. Call this for builtin
  /// layers. Returns whether any were returned.
  [[nodiscard]] bool removeExcessLayerLoopsForBuiltin(
      const diamond::engine::PatchIndexPath& containerPath,
      const diamond::engine::PatchID patchID);

  /// Removes any remaining loops of the specified layer. Call this for
  /// component layers. Returns whether any were returned.
  [[nodiscard]] bool removeExcessLayerLoopsForComponent(
      const diamond::engine::PatchIndexPath& containerPath,
      const diamond::engine::PatchID patchID);

  /// Helper to assert that the entire slice has been processed.
  void assertThatIteratorIsAtEnd(void) const;

#if DEBUG
  /// Helper to print out information about the slice.
  void print(void) const;
#endif
};
} // namespace renderer
} // namespace diamond::engine
