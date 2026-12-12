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
class ParticleLayerPatch final : public LayerPatch {
 public:
  [[nodiscard]] std::vector<Patch> prototypePatches(void) const override;
};

class BlurLayerPatch final : public LayerPatch {
 public:
  [[nodiscard]] std::vector<Patch> prototypePatches(void) const override;
};

class ReflectiveLayerPatch final : public LayerPatch {
 public:
  [[nodiscard]] std::vector<Patch> prototypePatches(void) const override;
};

// Liquid Glass container: owns the shared glass material + smoothness; its
// silhouette is the merged (metaball) union of its ReflectiveElement children.
class ReflectiveContainerLayerPatch final : public LayerPatch {
 public:
  [[nodiscard]] std::vector<Patch> prototypePatches(void) const override;
};

// A shape that participates in a ReflectiveContainer's merged glass. Carries
// only geometry (position/size/corner); the container reads its frame to build
// the SDF.
class ReflectiveElementLayerPatch final : public LayerPatch {
 public:
  [[nodiscard]] std::vector<Patch> prototypePatches(void) const override;
};

class CloneLayerPatch final : public LayerPatch {
 public:
  [[nodiscard]] PortTag loopedByLayerPortTag(void) const override {
    return LayerPorts::CloneSourceLayer;
  }

  [[nodiscard]] std::vector<Patch> prototypePatches(void) const override;

 private:
  const folly::F14FastSet<PatchObservedEvent>& observedEvents(
      void) const override;
};
} // namespace diamond::engine
