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

namespace diamond::engine {
class VideoLayerPatch final : public LayerPatch {
 public:
  using Ports = LayerPorts::VideoOutputPortTags;

  PATCH_PROTOTYPE_USES_STATE;

  // Note: LayerPatch defaults this to Never, but this has logic to run.
  [[nodiscard]] PatchEvaluationCondition evaluationCondition(
      void) const override {
    return PatchEvaluationCondition::Dynamic;
  }

  void evaluate(IPatchEvaluationContext& ctx) const override;

  [[nodiscard]] std::vector<Patch> prototypePatches(void) const override;
};

class HLSLayerPatch final : public LayerPatch {
 public:
  // Note: LayerPatch defaults this to Never, but this has logic to run.
  [[nodiscard]] PatchEvaluationCondition evaluationCondition(
      void) const override {
    return PatchEvaluationCondition::Dynamic;
  }

  void evaluate(IPatchEvaluationContext& ctx) const override;

  [[nodiscard]] std::vector<Patch> prototypePatches(void) const override;
};

class VideoInfoPatch final : public PatchPrototype {
 public:
  void evaluate(IPatchEvaluationContext& ctx) const override;

  [[nodiscard]] Patch prototypePatch(void) const override;

  /// Override to loop by the Video layer port.
  [[nodiscard]] PortTag loopedByLayerPortTag(void) const override;

 private:
  /// Override to specify layer info observed event.
  const folly::F14FastSet<PatchObservedEvent>& observedEvents(
      void) const override;
};
} // namespace diamond::engine
