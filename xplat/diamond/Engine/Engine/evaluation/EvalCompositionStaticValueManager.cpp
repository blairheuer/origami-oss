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

#include "EvalCompositionStaticValueManager.h"

#include <folly/MapUtil.h>
#include "../composition/composition.h"

namespace diamond::engine {
EvalCompositionStaticValueManager::EvalCompositionStaticValueManager(
    std::shared_ptr<const Composition> composition)
    : composition_(std::move(composition)),
      // Size to a power of 2 to avoid divisions for lookups.
      dirtyPortIDs_(128) {}

void EvalCompositionStaticValueManager::reset(void) {
  dirtyPortIDs_.clear();
}

void EvalCompositionStaticValueManager::beginFrame(void) {}

void EvalCompositionStaticValueManager::endFrame(void) {
  dirtyPortIDs_.clear();
}

void EvalCompositionStaticValueManager::markPortIDsAsDirty(
    const folly::F14FastSet<PortID>& portIDs) {
  dirtyPortIDs_.insert(portIDs.begin(), portIDs.end());
}

const folly::F14FastSet<PortID>&
EvalCompositionStaticValueManager::dirtyPortIDs() const {
  return dirtyPortIDs_;
}

#pragma mark - IExecStaticValueProvider

const Loop& EvalCompositionStaticValueManager::readStaticLoopOrDefault(
    const PortID portID,
    const Loop& defaultLoop) const {
  return composition_->readStaticLoopOrDefault(portID, defaultLoop);
}

std::optional<Loop> EvalCompositionStaticValueManager::readOptionalStaticValue(
    const PortID portID) const {
  return composition_->readOptionalStaticValue(portID);
}

size_t EvalCompositionStaticValueManager::staticValueCount(void) const {
  return composition_->loops().size();
}
} // namespace diamond::engine
