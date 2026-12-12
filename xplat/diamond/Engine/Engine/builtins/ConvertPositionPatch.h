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

#include <diamond/foundation/graph.h>
#include <diamond/foundation/render_layer_utils.h>
#include <diamond/foundation/value.h>
#include "layer_looped_prototype.h"

namespace diamond::engine {
class ConvertPositionPatch final : public PatchPrototype {
 public:
  enum Ports : PortTag {
    Position = 1000,
    Anchor = 1001,
    FromParentLayerID = 1002,

    ToParentLayerID = 1003,
    ToAnchor = 1004,

    // Output
    ConvertedPosition = 2000,
    Error = 2001,
  };

  [[nodiscard]] PortTag loopedByLayerPortTag(void) const override {
    /*
     If the "from" layer is looped, then we will output a loop. For example,
     if the "from" layer is a looped tableView row, then we should output
     the converted position for each of those looped views.
     */
    return Ports::FromParentLayerID;
  }

  void evaluate(IPatchEvaluationContext& ctx) const override;

  [[nodiscard]] Patch prototypePatch(void) const override;

 private:
  /// Override to specify layer loop count observed event.
  const folly::F14FastSet<PatchObservedEvent>& observedEvents(
      void) const override;
};
} // namespace diamond::engine
