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

#include <diamond/foundation/renderer_haptic.h>

namespace diamond::client::audio {
class IHapticPlayer {
 public:
  virtual void setHapticType(const diamond::engine::HapticType type) = 0;
  virtual void setCustomPattern(
      diamond::engine::Unstructured customPattern) = 0;
  virtual void playWithFrameNumber(
      const diamond::engine::FrameNumber frameNumber) = 0;
  virtual diamond::engine::FrameNumber lastPlayFrameNumber() const = 0;
};
} // namespace diamond::client::audio
