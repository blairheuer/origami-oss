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
#include "PatchState.h"

namespace diamond::engine {
struct RecorderPatchState : public PatchState {
 public:
  uint16_t nextRequestNum_ = 1;
};

#pragma mark - Camera Patch

struct CameraPatchState final : public RecorderPatchState {
 public:
  ID streamID_ = IDInvalid;
  ID videoID_ = IDInvalid;
  ID imageID_ = IDInvalid;

  uint16_t recordVideoRequestNum_ = 0;
  uint16_t lastRecordVideoRequestNum_ = 0;

  uint16_t captureImageRequestNum_ = 0;
  uint16_t lastCaptureImageRequestNum_ = 0;

  CameraType cameraType_ = CameraType::None;
};

#pragma mark - Microphone Patch

struct MicrophonePatchState final : public RecorderPatchState {
 public:
  ID soundID_ = IDInvalid;

  uint16_t recordSoundRequestNum_ = 0;
  uint16_t lastRecordSoundRequestNum_ = 0;
};

#pragma mark - Snapshot Patch

class SnapshotSharedAsyncPromise;

struct SnapshotPatchState final : public RecorderPatchState {
 public:
  /// The shared async promise for this snapshot.
  std::shared_ptr<SnapshotSharedAsyncPromise> promise;
};
} // namespace diamond::engine
