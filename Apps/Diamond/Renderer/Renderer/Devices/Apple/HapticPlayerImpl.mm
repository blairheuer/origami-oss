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

#include "HapticPlayerImpl.h"

namespace diamond::client::audio::apple {
HapticPlayerImpl::HapticPlayerImpl()
{
  _player = [DRHapticPlayer new];
}

void HapticPlayerImpl::setHapticType(const diamond::engine::HapticType type)
{
  _player.hapticType = type;
}

void HapticPlayerImpl::setCustomPattern(diamond::engine::Unstructured customPattern)
{
  _player.customPattern = std::move(customPattern);
}

void HapticPlayerImpl::playWithFrameNumber(diamond::engine::FrameNumber frameNumber)
{
  [_player playWithFrameNumber:frameNumber];
}

diamond::engine::FrameNumber HapticPlayerImpl::lastPlayFrameNumber() const
{
  return _player.lastPlayFrameNumber;
}
} // namespace diamond::client::audio::apple
