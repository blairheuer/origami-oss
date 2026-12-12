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
class BrowserChromePatch final : public PatchPrototype {
 public:
  // Commented-out items are not currently supported in Studio
  enum Ports : PortTag {
    Enable = 100,
    // WindowTitle    = 101,
    URL = 102,
    // Favicon        = 110,
    EnableBack = 111,
    EnableForward = 112,
  };

  // Always evaluate so we can pass information to renderer. If/when
  // the information is cached, we can change to evaluate only on changes.
  PATCH_PROTOTYPE_ALWAYS_NEEDS_EVALUATE;

  void evaluate(IPatchEvaluationContext& ctx) const override;

  [[nodiscard]] std::vector<Patch> prototypePatches(void) const override;
};

class BrowserButtonsPatch final : public PatchPrototype {
 public:
  enum Ports : PortTag {
    Back = 101,
    Forward = 102,
  };

  void evaluate(IPatchEvaluationContext& ctx) const override;

  [[nodiscard]] std::vector<Patch> prototypePatches(void) const override;

 private:
  /// Override to specify browser buttons observed event.
  const folly::F14FastSet<PatchObservedEvent>& observedEvents(
      void) const override;
};
} // namespace diamond::engine
