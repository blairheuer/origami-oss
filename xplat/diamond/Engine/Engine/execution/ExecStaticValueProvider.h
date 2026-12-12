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
#include <diamond/foundation/value.h>
#include <folly/container/F14Map.h>
#include "../core/IStaticValueProvider.h"

namespace diamond::engine {
/// Provides static values for a container. Note that these values are not
/// updated as the editor makes changes, so it should only be used for cases
/// that have truly static values.
class ExecStaticValueProvider final : public IStaticValueProvider {
 public:
  explicit ExecStaticValueProvider(const DValueMap& staticValues);
  ~ExecStaticValueProvider() = default;

#pragma mark - IStaticValueProvider
  const Loop& readStaticLoopOrDefault(
      const PortID portID,
      const Loop& defaultLoop) const override;
  std::optional<Loop> readOptionalStaticValue(
      const PortID portID) const override;
  size_t staticValueCount(void) const override;

  [[nodiscard]] const folly::F14FastSet<PortID>& dirtyPortIDs() const override;

  // Allow ExecComposition to update static values so that it can reuse the
  // static value provider when updating external components.
  friend class ExecComposition;

 private:
  /// Replaces the static values with new values. Should only be called by
  /// ExecComposition when reusing an instance of this when updating an
  /// ExecExternalComponent.
  void replaceStaticValues(const DValueMap& staticValues);

  /// The static loops to provide.
  DLoopMap staticLoops_;

  /// Always empty, because static values don't change in this provider
  const folly::F14FastSet<PortID> dirtyPortIDs_;
};
} // namespace diamond::engine
