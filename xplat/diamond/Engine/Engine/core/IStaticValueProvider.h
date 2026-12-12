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
#include <diamond/foundation/types.h>
#include <folly/Utility.h>
#include <folly/container/F14Set.h>

namespace diamond::engine {
/// Interface for classes that can provide static values.
class IStaticValueProvider : folly::NonCopyableNonMovable {
 public:
  /// Returns the static loop for the given port or the default if one does not
  /// exist.
  virtual const Loop& readStaticLoopOrDefault(
      const PortID portID,
      const Loop& defaultLoop) const = 0;

  /// Returns the static loop for the given port or std::nullopt if one does not
  /// exist.
  virtual std::optional<Loop> readOptionalStaticValue(
      const PortID portID) const = 0;

  /// Returns the IDs of ports with static values that changed this frame (in
  /// response to Editor actions). Most frames this is empty.
  [[nodiscard]] virtual const folly::F14FastSet<PortID>& dirtyPortIDs()
      const = 0;

  /// Returns the count of static values. Only used in debugging.
  virtual size_t staticValueCount(void) const = 0;

  virtual ~IStaticValueProvider() = default;
};
} // namespace diamond::engine
