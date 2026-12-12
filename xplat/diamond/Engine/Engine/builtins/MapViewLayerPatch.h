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
class MapViewLayerPatch final : public LayerPatch {
 public:
  enum Ports : PortTag {
    Loading = 2001,
    RegionChanged = 2002,
    VisibleMapCenter = 2003,
    VisibleMapSpan = 2004,
    LocatingUser = 2005,
    UserLocationAvailable = 2006,
    UserLocation = 2007,
  };

  PATCH_PROTOTYPE_USES_STATE

  [[nodiscard]] PatchEvaluationCondition evaluationCondition(
      void) const override {
    return PatchEvaluationCondition::Dynamic;
  }

  void evaluate(IPatchEvaluationContext& ctx) const override;

  [[nodiscard]] std::vector<Patch> prototypePatches(void) const override;

 private:
  const folly::F14FastSet<PatchObservedEvent>& observedEvents(
      void) const override;
};
} // namespace diamond::engine
