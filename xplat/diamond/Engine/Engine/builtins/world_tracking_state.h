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

#include "media_capture_state.h"

namespace diamond::engine {

struct WorldTrackingPatchState final : public RecorderPatchState {
 public:
  ID imageID_ = IDInvalid;

  uint16_t captureImageRequestNum_ = 0;
  uint16_t lastCaptureImageRequestNum_ = 0;
};

} // namespace diamond::engine
