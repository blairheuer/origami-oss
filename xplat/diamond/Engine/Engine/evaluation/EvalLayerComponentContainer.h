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

#include <cstdint>

#include "EvalLayerPatchInstance.h"

namespace diamond::engine {
class EvalLayerComponentInstance;

/// Container for EvalLayers inside each loop of an EvalLayerComponentContainer.
/// Note that this is not a layer itself, but a set of possible layers, so it
/// does not extend the EvalLayerPatchInstance base.
class EvalLayerComponentContainer final : public IEvalLayerCanSetSublayers,
                                          public IEvalLayerParent {
 public:
  explicit EvalLayerComponentContainer(
      EvalLayerComponentInstance* const instance);
  ~EvalLayerComponentContainer() = default;

  /// Returns the layer component instance to which this container belongs.
  EvalLayerComponentInstance* componentInstance(void) const;

  /// Returns the sublayers. Note that this is not an EvalLayerPatchInstance,
  /// but it does allow setting sublayers in a common way and this will just be
  /// read from the EvalLayerComponentInstance that owns it.
  const std::vector<EvalLayerPatchInstance*>& sublayers(void) const;

#pragma mark - IEvalLayerCanSetSublayers

  void setSublayers(std::vector<EvalLayerPatchInstance*> sublayers) override;

#pragma mark - IEvalLayerParent

  void childLayerHasChangeThatWouldAffectIntermediateLayerHierarchy(
      const FrameNumber currentFrame) override;

  void childLayerHasChangeToZIndex(const FrameNumber currentFrame) override;

 private:
  /// The layer component instance to which this container belongs.
  EvalLayerComponentInstance* const instance_ = nullptr;

  /// The sublayers for this container.
  std::vector<EvalLayerPatchInstance*> sublayers_;
};
} // namespace diamond::engine
