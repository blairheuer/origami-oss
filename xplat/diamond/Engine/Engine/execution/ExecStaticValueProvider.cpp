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

#include "ExecStaticValueProvider.h"

#include <diamond/foundation/LoopUtils.h>
#include <folly/MapUtil.h>

namespace diamond::engine {
ExecStaticValueProvider::ExecStaticValueProvider(const DValueMap& staticValues)
    : staticLoops_(convertValueMapToLoopMap(staticValues)) {}

const Loop& ExecStaticValueProvider::readStaticLoopOrDefault(
    const PortID portID,
    const Loop& defaultLoop) const {
  return folly::get_ref_default(staticLoops_, portID, defaultLoop);
}

std::optional<Loop> ExecStaticValueProvider::readOptionalStaticValue(
    const PortID portID) const {
  return folly::get_optional<std::optional>(staticLoops_, portID);
}

const folly::F14FastSet<PortID>& ExecStaticValueProvider::dirtyPortIDs() const {
  // Note that these values never change, so this is always empty
  return dirtyPortIDs_;
}

size_t ExecStaticValueProvider::staticValueCount(void) const {
  return staticLoops_.size();
}

void ExecStaticValueProvider::replaceStaticValues(
    const DValueMap& staticValues) {
  staticLoops_ = convertValueMapToLoopMap(staticValues);
}
} // namespace diamond::engine
