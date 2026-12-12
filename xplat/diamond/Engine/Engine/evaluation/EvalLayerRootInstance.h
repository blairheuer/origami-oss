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

#include "EvalLayerContainerInstance.h"

namespace diamond::engine {
class EvalContainerInstance;

/// EvalLayer for the root EvalContainerInstance.
class EvalLayerRootInstance final : public EvalLayerContainerInstance,
                                    public IEvalLayerCanSetSublayers {
 public:
  EvalLayerRootInstance(
      EvalContainerInstance* const instance,
      const FrameNumber currentFrame);
  ~EvalLayerRootInstance() override = default;

#pragma mark - EvalLayerPatchInstance

  [[nodiscard]] const std::vector<EvalLayerPatchInstance*>& sublayers(
      void) const override;

#pragma mark - IEvalLayerCanSetSublayers

  void setSublayers(std::vector<EvalLayerPatchInstance*> sublayers) override;

 private:
  /// The sublayers for the root.
  std::vector<EvalLayerPatchInstance*> sublayers_;
};
} // namespace diamond::engine
