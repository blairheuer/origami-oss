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

#include <diamond/foundation/editor_data.h>
#include <diamond/foundation/graph.h>
#include <diamond/foundation/layer_ports.h>
#include <diamond/foundation/value.h>
#include <folly/container/F14Set-fwd.h>
#include "layer_looped_prototype.h"
#include "prototype.h"

namespace diamond::engine {
class LayerPatch : public PatchPrototype {
 public:
  [[nodiscard]] PatchEvaluationCondition evaluationCondition(
      void) const override {
    return PatchEvaluationCondition::Never;
  }

  void evaluate(IPatchEvaluationContext& ctx) const override;
  [[nodiscard]] std::vector<Patch> prototypePatches(void) const override;
};

class SublayerContainerLayerPatch final : public LayerPatch {
 public:
  [[nodiscard]] std::vector<Patch> prototypePatches(void) const override;
};

class ShapeLayerPatch final : public LayerPatch {
 public:
  [[nodiscard]] std::vector<Patch> prototypePatches(void) const override;
};

class RectangleLayerPatch final : public LayerPatch {
 public:
  [[nodiscard]] std::vector<Patch> prototypePatches(void) const override;
};

class EllipseLayerPatch final : public LayerPatch {
 public:
  [[nodiscard]] std::vector<Patch> prototypePatches(void) const override;
};

class FillLayerPatch final : public LayerPatch {
 public:
  [[nodiscard]] std::vector<Patch> prototypePatches(void) const override;
};

class GradientLayerPatch final : public LayerPatch {
 public:
  [[nodiscard]] std::vector<Patch> prototypePatches(void) const override;
};

#pragma mark - LayerInfoPatch

class LayerInfoPatch final : public LayerLoopedPatchPrototype {
 public:
  using Ports = LayerPorts::LayerInfoOutputPortTags;

  void evaluate(IPatchEvaluationContext& ctx) const override;
  [[nodiscard]] Patch prototypePatch(void) const override;

 private:
  /// Override to specify layer info observed event.
  const folly::F14FastSet<PatchObservedEvent>& observedEvents(
      void) const override;
};

class LayerPerspectiveGroupPatch final : public LayerPatch {
 public:
  [[nodiscard]] std::vector<Patch> prototypePatches(void) const override;
};
} // namespace diamond::engine
