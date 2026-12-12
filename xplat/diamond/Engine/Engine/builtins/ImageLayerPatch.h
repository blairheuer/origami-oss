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

#include "layers.h"
#include "prototype.h"

namespace diamond::engine {
class ImageLayerPatch final : public PatchPrototype {
 public:
  enum Ports : PortTag {
    Loading = 2001,
  };

  PATCH_PROTOTYPE_USES_STATE;

  void evaluate(IPatchEvaluationContext& ctx) const override;

  [[nodiscard]] Patch prototypePatch(void) const override;

 private:
  /// Helper that sets common outputs.
  void setNaturalSizeAndScale(
      const IPatchEvaluationContext& ctx,
      const LoopIndex loopIndex,
      const Loop& inputLoopImage,
      Loop& outputLoopNaturalSize,
      Loop& outputLoopLayerScale) const;
};
} // namespace diamond::engine
