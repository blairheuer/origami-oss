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

#include <diamond/foundation/Loop.h>
#include <folly/container/F14Set.h>
#include "../core/IStaticValueProvider.h"

namespace diamond::engine {
class Composition;

/// Provides static values for the composition which includes the root and
/// document components. Note that this will be updated as the document is
/// updated and has dirty state. There must be one of these per Evaluator
/// because of dirty state.
class EvalCompositionStaticValueManager final : public IStaticValueProvider {
 public:
  explicit EvalCompositionStaticValueManager(
      std::shared_ptr<const Composition> composition);

  /// Call to reset.
  void reset(void);

  /// Call at the beginning of a frame.
  void beginFrame(void);

  /// Call at the end of a frame.
  void endFrame(void);

  /// Marks the ports as dirty for this frame.
  void markPortIDsAsDirty(const folly::F14FastSet<PortID>& portIDs);

  [[nodiscard]] const folly::F14FastSet<PortID>& dirtyPortIDs() const override;

#pragma mark - IStaticValueProvider
  const Loop& readStaticLoopOrDefault(
      const PortID portID,
      const Loop& defaultLoop) const override;
  std::optional<Loop> readOptionalStaticValue(
      const PortID portID) const override;
  size_t staticValueCount(void) const override;

 private:
  /// The composition where static values are stored.
  const std::shared_ptr<const Composition> composition_;

  /// Ports that have static values change.
  folly::F14FastSet<PortID> dirtyPortIDs_;
};
} // namespace diamond::engine
