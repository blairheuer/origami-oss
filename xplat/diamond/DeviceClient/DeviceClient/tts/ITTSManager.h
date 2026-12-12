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

#include <diamond/foundation/speech_synthesis_info_generated.h>

#include <functional>
#include <memory>
#include <string>
#include <vector>

namespace diamond::client::tts {

using SpeechSynthesisCallback = std::function<void(
    const diamond::engine::PatchIndexPath& indexPath,
    const std::string& text,
    int rangeStart,
    int rangeLength)>;

/// Interface for platform-specific Text-to-Speech (TTS) implementations.
///
/// This interface abstracts the native TTS APIs (AVSpeechSynthesizer on Apple,
/// TextToSpeech on Android) and provides real-time word highlighting support
/// by reporting the current spoken word's range within the text.
///
/// Implementations should process speech synthesis requests from the Engine
/// and provide responses with the currently spoken word information for
/// real-time highlighting in the UI.
class ITTSManager : public std::enable_shared_from_this<ITTSManager> {
 public:
  virtual ~ITTSManager() = default;

  virtual void setCallback(SpeechSynthesisCallback callback) = 0;

  virtual void processRequests(
      const std::vector<diamond::engine::SpeechSynthesisRequest>& requests) = 0;

  virtual std::vector<diamond::engine::SpeechSynthesisResponse> getResponses()
      const = 0;

  virtual void clearResponses() = 0;
};

} // namespace diamond::client::tts
