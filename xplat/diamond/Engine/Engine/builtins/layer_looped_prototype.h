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

#include <diamond/foundation/PatchObservedEvent_generated.h>
#include <folly/container/F14Set-fwd.h>
#include "prototype.h"

namespace diamond::engine {
/// Derive from this class if looped by a layer port but observing no layer
/// events.
class LayerLoopedPatchPrototype : public PatchPrototype {
 public:
  /// Override to return the Layer port.
  [[nodiscard]] PortTag loopedByLayerPortTag(void) const override;
};

/// Derive from this class if looped by a layer port and observing interactions.
class InteractionLayerLoopedPatchPrototype : public LayerLoopedPatchPrototype {
 private:
  /// Override to specify interaction layer and layer loop count observed
  /// events.
  const folly::F14FastSet<PatchObservedEvent>& observedEvents(
      void) const override;
};

/// Derive from this class if looped by a layer port and observing hovers.
class HoverLayerLoopedPatchPrototype : public LayerLoopedPatchPrototype {
 private:
  /// Override to specify hover layer and layer loop count observed events.
  const folly::F14FastSet<PatchObservedEvent>& observedEvents(
      void) const override;
};
} // namespace diamond::engine
