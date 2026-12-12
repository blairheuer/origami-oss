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

#include <diamond/foundation/PatchIndexPath.h>
#include <diamond/foundation/defs.h>
#include <diamond/foundation/types.h>
#include "SharedAsyncPromise.h"

namespace diamond::engine {
class SharedAsyncPromiseKey;
class IPatchEvaluationContext;

/**
 NetworkRequestSharedAsyncPromise makes an async network request, stores
 the result, and updates the state based on how it resolved.
 */
class SnapshotSharedAsyncPromise final : public SharedAsyncPromise {
 public:
  SnapshotSharedAsyncPromise(
      const std::shared_ptr<const SharedAsyncPromiseKey>& key,
      PatchIndexPath recorderPath,
      PatchIndexPath layerPath,
      const uint16_t captureRequestNum);
  ~SnapshotSharedAsyncPromise() override = default;

  /// Updates the promise with the context, making any necessary media
  /// capture requests, checking for results, and updating state.
  void updateWithContext(IPatchEvaluationContext& ctx);

  /// Returns the image identifier for the snapshot.
  ID snapshotImageID(void) const;

#pragma mark - SharedAsyncPromise
  void initialize(void) override;

 private:
  // The recorder path for snapshotting.
  const PatchIndexPath recorderPath_;
  // The layer path to snapshot.
  const PatchIndexPath layerPath_;
  // The number of this capture request.
  const uint16_t captureRequestNum_;

  // The snapshot image identifier.
  ID snapshotImageID_ = IDInvalid;
};
} // namespace diamond::engine
