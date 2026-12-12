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

#include <memory>

#include <diamond/foundation/PatchIndexPath.h>
#include "SharedAsyncPromiseKey.h"

namespace diamond::engine {
/**
 PatchIndexPathSharedAsyncPromiseKey uniquely identifies a promise using the
 PatchIndexPath of the patch instance. Can be used for any promise that is
 unique enough just using this to avoid more expensive key comparisons.

 Note if you need to be able to do this every frame, then specify the frame
 number too.
*/
class PatchIndexPathSharedAsyncPromiseKey final : public SharedAsyncPromiseKey {
 public:
  explicit PatchIndexPathSharedAsyncPromiseKey(
      PatchIndexPath patchIndexPath,
      FrameNumber frameNumber = 0);
  ~PatchIndexPathSharedAsyncPromiseKey() override = default;

#pragma mark - SharedAsyncPromiseKey
  bool operator==(const SharedAsyncPromiseKey& other) const override;

 private:
  /// The PatchIndexPath of the patch making this request.
  const PatchIndexPath patchIndexPath_;

  /// Optionally the frame number when the promise can be queued.
  const FrameNumber frameNumber_;
};
} // namespace diamond::engine
