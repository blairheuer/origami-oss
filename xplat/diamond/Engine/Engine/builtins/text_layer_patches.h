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

#include <folly/container/F14Set-fwd.h>
#include "layers.h"

namespace diamond::engine {
class TextLayerPatch final : public LayerPatch {
 public:
  [[nodiscard]] std::vector<Patch> prototypePatches(void) const override;
};

class TextInputLayerPatch final : public LayerPatch {
 public:
  using Ports = LayerPorts::TextInputLayerOutputPortTags;

  PATCH_PROTOTYPE_USES_STATE;

  // Note: LayerPatch defaults this to Never, but this has logic to run.
  [[nodiscard]] PatchEvaluationCondition evaluationCondition(
      void) const override {
    return PatchEvaluationCondition::Dynamic;
  }

  void evaluate(IPatchEvaluationContext& ctx) const override;

  [[nodiscard]] std::vector<Patch> prototypePatches(void) const override;

 private:
  /// Override to specify text input and text input status observed events.
  const folly::F14FastSet<PatchObservedEvent>& observedEvents(
      void) const override;
};

class TextInputInfoPatch final : public PatchPrototype {
 public:
  using Ports = LayerPorts::TextInputInfoOutputPortTags;

  void evaluate(IPatchEvaluationContext& ctx) const override;

  [[nodiscard]] Patch prototypePatch(void) const override;

 private:
  /// Override to specify text input status observed events.
  const folly::F14FastSet<PatchObservedEvent>& observedEvents(
      void) const override;
};

class KeyboardInfoPatch final : public PatchPrototype {
 public:
  using Ports = LayerPorts::KeyboardInfoOutputPortTags;

  void evaluate(IPatchEvaluationContext& ctx) const override;

  [[nodiscard]] Patch prototypePatch(void) const override;

 private:
  /// Override to specify text input and text input status observed events.
  const folly::F14FastSet<PatchObservedEvent>& observedEvents(
      void) const override;
};
} // namespace diamond::engine
