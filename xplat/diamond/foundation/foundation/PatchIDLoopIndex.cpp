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

#include "PatchIDLoopIndex.h"

#include <tuple>

namespace diamond::engine {
bool PatchIDLoopIndex::operator==(const PatchIDLoopIndex& other) const {
  return patchID == other.patchID && loopIndex == other.loopIndex;
}

bool PatchIDLoopIndex::operator!=(const PatchIDLoopIndex& other) const {
  return !(*this == other);
}

bool PatchIDLoopIndex::operator<(const PatchIDLoopIndex& other) const {
  return std::tie(patchID, loopIndex) <
      std::tie(other.patchID, other.loopIndex);
}
} // namespace diamond::engine
