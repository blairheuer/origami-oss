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

#include <functional>
#include <memory>
#include <optional>
#include <string>
#include <vector>

#include <diamond/foundation/Resource.h>
#include <diamond/foundation/types.h>

namespace diamond::engine {

/// Abstract interface for asynchronous Base64 encoding/decoding.
/// jscore depends on this interface; the Engine provides a concrete
/// implementation that is injected at runtime (same pattern as
/// INetworkRequestManager).
class IBase64Provider {
 public:
  virtual ~IBase64Provider() = default;

  /// Callback invoked when an encode or decode operation completes.
  /// Exactly one of resultString, resultData, or resultResource will be set
  /// on success. On failure, error will be set.
  using Base64Callback = std::function<void(
      ID requestId,
      std::optional<std::string> resultString,
      std::optional<std::vector<uint8_t>> resultData,
      std::shared_ptr<Resource> resultResource,
      std::optional<std::string> error)>;

  /// Asynchronously encode raw bytes to a base64 string.
  /// Returns a request ID for tracking/cancellation.
  virtual ID encode(
      const std::vector<uint8_t>& data,
      Base64Callback callback) = 0;

  /// Asynchronously decode a base64 string.
  /// targetType determines the output format:
  ///   "text"        → resultString (decoded UTF-8 string)
  ///   "arraybuffer" → resultData (decoded raw bytes)
  ///   "image"       → resultResource (ImageResource)
  ///   "sound"       → resultResource (SoundResource)
  ///   "video"       → resultResource (VideoResource)
  /// Returns a request ID for tracking/cancellation.
  virtual ID decode(
      const std::string& base64String,
      const std::string& targetType,
      Base64Callback callback) = 0;

  /// Cancel a pending encode/decode operation.
  virtual void cancelRequest(ID requestId) = 0;
};

} // namespace diamond::engine
