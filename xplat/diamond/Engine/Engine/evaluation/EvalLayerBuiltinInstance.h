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

#include "EvalLayerPatchInstance.h"

namespace diamond::engine {
class EvalBuiltinInstance;

/// EvalLayer for EvalBuiltinInstances.
class EvalLayerBuiltinInstance final : public EvalLayerPatchInstance,
                                       public IEvalLayerCanSetSublayers,
                                       public IEvalLayerCanSetMaskedLayers {
 public:
  EvalLayerBuiltinInstance(
      EvalBuiltinInstance* const instance,
      const FrameNumber currentFrame);
  ~EvalLayerBuiltinInstance() override = default;

  /// Returns the instance that backs this layer.
  EvalBuiltinInstance* builtinInstance(void);

#pragma mark - EvalLayerPatchInstance

  [[nodiscard]] const std::vector<EvalLayerPatchInstance*>& sublayers(
      void) const override;
  [[nodiscard]] const std::vector<EvalLayerPatchInstance*>& maskedLayers(
      void) const override;
  [[nodiscard]] EvalLayerBuiltinInstance* asBuiltinInstance(void) override;

#pragma mark - IEvalLayerCanSetSublayers

  void setSublayers(std::vector<EvalLayerPatchInstance*> sublayers) override;

#pragma mark - IEvalLayerCanSetMaskedLayers

  void setMaskedLayers(std::vector<EvalLayerPatchInstance*> sublayers) override;

 private:
  /// The instance that backs this layer.
  EvalBuiltinInstance* instance_ = nullptr;

  /// The sublayers for this layer.
  std::vector<EvalLayerPatchInstance*> sublayers_;

  /// The masked layers for this layer.
  std::vector<EvalLayerPatchInstance*> maskedLayers_;
};
} // namespace diamond::engine
