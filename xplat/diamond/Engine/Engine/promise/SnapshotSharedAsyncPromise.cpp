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

#include "SnapshotSharedAsyncPromise.h"

#include <diamond/foundation/render_capture_generated.h>
#include "../evaluator/IPatchEvaluationContext.h"

namespace diamond::engine {
SnapshotSharedAsyncPromise::SnapshotSharedAsyncPromise(
    const std::shared_ptr<const SharedAsyncPromiseKey>& key,
    PatchIndexPath recorderPath,
    PatchIndexPath layerPath,
    const uint16_t captureRequestNum)
    : SharedAsyncPromise(key),
      recorderPath_(std::move(recorderPath)),
      layerPath_(std::move(layerPath)),
      captureRequestNum_(captureRequestNum) {}

void SnapshotSharedAsyncPromise::initialize(void) {
  // Everything handled in updateWithContext with PatchEvaluationContext.
}

void SnapshotSharedAsyncPromise::updateWithContext(
    IPatchEvaluationContext& ctx) {
  std::lock_guard<std::recursive_mutex> lock(mutex_);

  // Flag to determine whether we still want to request a snapshot.
  // Note that capture only happens on the primary evaluator, so by
  // default we will not request if not the primary.
  bool shouldRequestSnapshot = ctx.isPrimaryEvaluator();

  if (state() == SharedAsyncPromiseState::PENDING) {
    // Check if we have an identifier for the capture request. Any evaluator
    // can resolve the request since the resource may already be captured.
    const ID imageID =
        ctx.getCapturedResourceID(recorderPath_, captureRequestNum_);
    if (imageID != IDInvalid) {
      // If we have an identifier, then store it and resolve completed!
      snapshotImageID_ = imageID;
      resolveWithState(SharedAsyncPromiseState::COMPLETED);
      shouldRequestSnapshot = false;
    }
  } else {
    // If this is no longer pending, then we do not want to request a
    // snapshot anymore.
    shouldRequestSnapshot = false;
  }

  // Send the capture request if desired!
  if (shouldRequestSnapshot) {
    ctx.addMediaCaptureSettings((CaptureSettings){
        .recorderPath = recorderPath_,
        .recorderType = RecorderType::SCREEN,
        .enabled = true,
        .captureImageRequestNum = captureRequestNum_,
        .layerPath = layerPath_,
    });
  }
}

ID SnapshotSharedAsyncPromise::snapshotImageID(void) const {
  return snapshotImageID_;
}
} // namespace diamond::engine
