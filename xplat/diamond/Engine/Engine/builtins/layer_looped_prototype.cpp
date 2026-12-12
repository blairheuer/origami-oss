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

#include <diamond/foundation/editor_data.h>
#include <folly/container/F14Set.h>

#include "InteractionPatch.h"

namespace diamond::engine {
PortTag LayerLoopedPatchPrototype::loopedByLayerPortTag(void) const {
  // These patches all have a layer port with this tag that should be used.
  return InteractionPatch::Ports::LayerID;
}

const folly::F14FastSet<PatchObservedEvent>&
InteractionLayerLoopedPatchPrototype::observedEvents(void) const {
  static folly::F14FastSet<PatchObservedEvent> observedEvents = {
      PatchObservedEvent::LayerInteraction,
      PatchObservedEvent::LayerLoopCount,
  };
  return observedEvents;
}

const folly::F14FastSet<PatchObservedEvent>&
HoverLayerLoopedPatchPrototype::observedEvents(void) const {
  static folly::F14FastSet<PatchObservedEvent> observedEvents = {
      PatchObservedEvent::LayerHover,
      PatchObservedEvent::LayerLoopCount,
  };
  return observedEvents;
}
} // namespace diamond::engine
