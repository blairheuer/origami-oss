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
#include "prototype.h"

namespace diamond::engine {
class KeyboardPatch final : public PatchPrototype {
 public:
  enum Ports : PortTag {
    Key = 1,
    Down = 1001,
  };

  void evaluate(IPatchEvaluationContext& ctx) const override;

  [[nodiscard]] Patch prototypePatch(void) const override;

 private:
  /// NOTE: This patch will receive events for all keyboard keys, not just the
  /// one it cares about. If this becomes a performance issue, then look into
  /// adding support to EvalEventManager to specify which key each loop index of
  /// the patch instance is observing. Override to specify client keyboard
  /// observed event.
  const folly::F14FastSet<PatchObservedEvent>& observedEvents(
      void) const override;
};
} // namespace diamond::engine
