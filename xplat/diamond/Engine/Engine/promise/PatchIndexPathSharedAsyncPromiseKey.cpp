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

#include "PatchIndexPathSharedAsyncPromiseKey.h"

#include <typeinfo>

namespace diamond::engine {
PatchIndexPathSharedAsyncPromiseKey::PatchIndexPathSharedAsyncPromiseKey(
    PatchIndexPath patchIndexPath,
    FrameNumber frameNumber)
    : SharedAsyncPromiseKey(),
      patchIndexPath_(std::move(patchIndexPath)),
      frameNumber_(frameNumber) {}

bool PatchIndexPathSharedAsyncPromiseKey::operator==(
    const SharedAsyncPromiseKey& otherBase) const {
  // Make sure that the other is also a network request, otherwise not equal.
  const PatchIndexPathSharedAsyncPromiseKey* const other =
      dynamic_cast<const PatchIndexPathSharedAsyncPromiseKey*>(&otherBase);
  if (other == nullptr) {
    return false;
  }

  // The PatchIndexPaths must be the same for these to be equal.
  return patchIndexPath_ == other->patchIndexPath_ &&
      frameNumber_ == other->frameNumber_;
}
} // namespace diamond::engine
