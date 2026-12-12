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
#include <optional>

#include <diamond/foundation/PatchIndexPath.h>
#include <diamond/foundation/builtins_generated.h>
#include <diamond/foundation/types.h>

namespace diamond::engine {
class EvalBuiltinInstance;

namespace renderer {
class IntermediateLayer final {
 public:
  IntermediateLayer(
      EvalBuiltinInstance* instance,
      PatchIndexPath originalLayerPath,
      std::optional<PatchIndexPath> renamedLayerPath,
      const FrameNumber frameNumber);

  // We update these lists with insertions and deletions, so we use a linked
  // list instead of vector
  std::list<IntermediateLayer> sublayers;
  std::list<IntermediateLayer> maskedLayers;

  // Whether this is the root. If not, it must have some patch associated with
  // it.
  bool isRoot(void) const;

  // The builtin associated with this IntermediateLayer.
  Builtin builtin(void) const;

  // This returns the FrameNumber that this layer, or any of the recursive
  // children (sublayers + maskedlayers) were created or destroyed. If a
  // forceUpdate happens (which is triggered by the Editor modifying the
  // composition) then these will all reset to the current frameNumber.
  FrameNumber recursiveChildAddedOrDeleted(void) const;

  void setRecursiveChildAddedOrDeleted(const FrameNumber frame);

  /// Whether to reverse the z-index of sublayers for displaying.
  bool shouldReverseSublayerZIndex(void) const;

  /// Sets whether to reverse the z-index of sublayers for display.
  void setReverseSublayerZIndex(const bool reverse);

  /// The z-index for this layer.
  Integer zIndex(void) const;

  /// Sets the z-index for this layer.
  void setZIndex(const Integer zIndex);

  bool operator==(const IntermediateLayer& other) const;

  // Builtin instance.
  [[nodiscard]] EvalBuiltinInstance* instance(void) const;

  /// The layer path.
  const PatchIndexPath& layerPath(void) const;

  /// The original layer path ignoring any renames for components.
  const PatchIndexPath& originalLayerPath(void) const;

#if DEBUG
  /// Prints out the IntermediateLayer recursively.
  void print(const size_t indent = 0, const bool mask = false) const;
#endif
 private:
  const PatchIndexPath originalLayerPath_;
  const std::optional<PatchIndexPath> renamedLayerPath_ = std::nullopt;

  // Builtin instance. Will be nullptr if layer is root.
  // There is only one true root of the tree.
  EvalBuiltinInstance* const instance_ = nullptr;

  // The frame when this or a descendent was added or deleted.
  FrameNumber recursiveChildAddedOrDeleted_;

  /// Whether to reverse the z-index of sublayers for display.
  bool reverseSublayerZIndex_ = false;

  /// The z-index for this layer.
  Integer zIndex_ = 0;
};
} // namespace renderer
} // namespace diamond::engine
