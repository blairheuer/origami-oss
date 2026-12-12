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

#include <memory>

#include <diamond/foundation/LoopDefs.h>
#include "EvalLayerComponentVirtualSublayer.h"
#include "EvalLayerPatchInstance.h"

namespace diamond::engine {
class EvalLayerComponentInstance;

/// Class that connects the EvalLayerComponentVirtualSublayers inside each
/// EvalLayerComponentContainer to the actual EvalLayerPatchInstances that back
/// the layers. This level of indirection exists as each layer only has one
/// instance that backs it so we cannot put it in multiple hierarchies directly.
class EvalLayerComponentSublayerPlaceholder final
    : public IEvalLayerCanSetSublayers,
      public IEvalLayerParent {
 public:
  explicit EvalLayerComponentSublayerPlaceholder(
      EvalLayerComponentInstance* const instance);
  ~EvalLayerComponentSublayerPlaceholder() = default;

  /// The layer component instance to which this belongs.
  EvalLayerComponentInstance* layerComponentInstance(void);

  /// Called to adjust the loop count of to add/remove
  /// EvalLayerComponentVirtualSublayers as needed.
  void setContainerLoopCount(
      const LoopCount loopCount,
      const FrameNumber currentFrame);

  /// Returns the virtual sublayer for the container loop index.
  [[nodiscard]] EvalLayerComponentVirtualSublayer* virtualSublayer(
      const LoopIndex containerLoopIndex);

  /// Returns the sublayers. Note that this is not an EvalLayerPatchInstance,
  /// but it does allow setting sublayers in a common way and this will just be
  /// read when needed.
  const std::vector<EvalLayerPatchInstance*>& sublayers(void) const;

#pragma mark - IEvalLayerCanSetSublayers

  void setSublayers(std::vector<EvalLayerPatchInstance*> sublayers) override;

#pragma mark - IEvalLayerParent

  void childLayerHasChangeThatWouldAffectIntermediateLayerHierarchy(
      const FrameNumber currentFrame) override;

  void childLayerHasChangeToZIndex(const FrameNumber currentFrame) override;

 private:
  /// The layer component instance for this placeholder.
  EvalLayerComponentInstance* const instance_ = nullptr;

  /// A placeholder can have multiple virtual sublayers if it is in a looped
  /// container, so we have to track one for each loop index. NOTE: We have to
  /// store these in std::unique_ptrs so that the memory is stable when resized.
  std::vector<std::unique_ptr<EvalLayerComponentVirtualSublayer>>
      virtualSublayers_;

  /// The sublayers that this represents.
  std::vector<EvalLayerPatchInstance*> sublayers_;
};
} // namespace diamond::engine
