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

#include <diamond/foundation/LoopDefs.h>
#include <folly/container/F14Map.h>
#include <folly/container/F14Set.h>
#include "EvalLayerComponentContainer.h"
#include "EvalLayerComponentSublayerPlaceholder.h"
#include "EvalLayerContainerInstance.h"

namespace diamond::engine {
class EvalContainerInstance;

/// EvalLayer for the component EvalContainerInstances.
class EvalLayerComponentInstance final : public EvalLayerContainerInstance,
                                         public IEvalLayerCanSetMaskedLayers {
 public:
  EvalLayerComponentInstance(
      EvalContainerInstance* const instance,
      const FrameNumber currentFrame);
  ~EvalLayerComponentInstance() override = default;

#pragma mark - EvalLayerComponentContainer

  /// Called to adjust the loop count of to add/remove
  /// EvalLayerComponentContainers as needed.
  void setContainerLoopCount(
      const LoopCount loopCount,
      const FrameNumber currentFrame);

  /// Returns the EvalLayerComponentContainer for the given loop index.
  [[nodiscard]] EvalLayerComponentContainer* containerForLoopIndex(
      const LoopIndex loopIndex);

  /// Returns the container loop count.
  [[nodiscard]] LoopCount containerLoopCount(void) const;

#pragma mark - EvalLayerComponentSublayerPlaceholder

  /// Called to make sure we have placeholders setup for all and only existing
  /// ids.
  void setSublayerPlaceholderIDs(
      const folly::F14FastSet<PatchID>& sublayerPlaceholderIDs);

  /// Returns the sublayer placeholder for the given identifier.
  [[nodiscard]] EvalLayerComponentSublayerPlaceholder* sublayerPlaceholder(
      const PatchID sublayerPlaceholderID);

#pragma mark - EvalLayerPatchInstance

  [[nodiscard]] const std::vector<EvalLayerPatchInstance*>& maskedLayers(
      void) const override;
  [[nodiscard]] EvalLayerComponentInstance* asComponentInstance(void) override;

#pragma mark - IEvalLayerCanSetMaskedLayers

  void setMaskedLayers(
      std::vector<EvalLayerPatchInstance*> maskedLayers) override;

 private:
  /// The EvalLayerComponentContainer for each loop of the
  /// EvalLayerComponentInstance. NOTE: We have to store these in
  /// std::unique_ptrs so that the memory is stable when resized.
  std::vector<std::unique_ptr<EvalLayerComponentContainer>> containers_ = {};

  /// Placeholders for virtual sublayers in each loop of this layer component
  /// instance.
  folly::F14NodeMap<PatchID, EvalLayerComponentSublayerPlaceholder>
      placeholders_ = {};

  /// The masked layers for this layer.
  std::vector<EvalLayerPatchInstance*> maskedLayers_;
};
} // namespace diamond::engine
