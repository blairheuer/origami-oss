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

#import <AVFoundation/AVFoundation.h>

#include <DeviceClient/tts/ITTSManager.h>

@class DRTTSManager;

namespace diamond::client::tts::apple {
class TTSManagerImpl final : public ITTSManager {
public:
  explicit TTSManagerImpl();
  ~TTSManagerImpl() override;

  void setCallback(SpeechSynthesisCallback callback) override;

  void processRequests(const std::vector<diamond::engine::SpeechSynthesisRequest> &requests) override;

  std::vector<diamond::engine::SpeechSynthesisResponse> getResponses() const override;

  void clearResponses() override;

private:
  DRTTSManager *ttsManager_;
};
} // namespace diamond::client::tts::apple
