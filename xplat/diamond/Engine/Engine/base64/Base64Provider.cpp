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

#include "Base64Provider.h"

#include <diamond/core/didentifier.h>
#include <diamond/foundation/ImageResource.h>
#include <diamond/foundation/SoundResource.h>
#include <diamond/foundation/VideoResource.h>
#include <diamond/image/ImageUtils.h>
#include <folly/executors/GlobalExecutor.h>
#include <folly/base64.h>

namespace diamond::engine {

ID Base64Provider::encode(
    const std::vector<uint8_t>& data,
    Base64Callback callback) {
  const ID requestId = nextId_++;

  folly::getGlobalCPUExecutor()->add([this,
                                      requestId,
                                      data = data,
                                      callback = std::move(callback)]() {
    // Check cancellation before doing work.
    {
      std::lock_guard<std::mutex> lock(cancelMutex_);
      if (cancelledIds_.count(requestId)) {
        cancelledIds_.erase(requestId);
        return;
      }
    }

    try {
      std::string encoded = folly::base64Encode(
          std::string_view(reinterpret_cast<const char*>(data.data()), data.size()));
      callback(
          requestId, std::move(encoded), std::nullopt, nullptr, std::nullopt);
    } catch (...) {
      callback(
          requestId,
          std::nullopt,
          std::nullopt,
          nullptr,
          std::string("Base64 encoding failed"));
    }
  });

  return requestId;
}

ID Base64Provider::decode(
    const std::string& base64String,
    const std::string& targetType,
    Base64Callback callback) {
  const ID requestId = nextId_++;

  folly::getGlobalCPUExecutor()->add([this,
                                      requestId,
                                      base64String = base64String,
                                      targetType = targetType,
                                      callback = std::move(callback)]() {
    // Check cancellation before doing work.
    {
      std::lock_guard<std::mutex> lock(cancelMutex_);
      if (cancelledIds_.count(requestId)) {
        cancelledIds_.erase(requestId);
        return;
      }
    }

    // Decode the base64 string.
    std::string decodedData;
    try {
      decodedData = folly::base64Decode(base64String);
    } catch (const folly::base64_decode_error&) {
      // Invalid base64 input.
    }

    if (decodedData.empty()) {
      callback(
          requestId,
          std::nullopt,
          std::nullopt,
          nullptr,
          std::string("Invalid base64 input"));
      return;
    }

    if (targetType == "text") {
      callback(
          requestId,
          std::move(decodedData),
          std::nullopt,
          nullptr,
          std::nullopt);
    } else if (targetType == "arraybuffer") {
      std::vector<uint8_t> bytes(decodedData.begin(), decodedData.end());
      callback(
          requestId, std::nullopt, std::move(bytes), nullptr, std::nullopt);
    } else if (targetType == "image") {
      const auto info = image::imageInfoFromData(
          (unsigned char*)decodedData.data(), decodedData.size());

      if (image::isImageInfoValid(info)) {
        const std::string cacheName =
            image::generateUniqueImageNameWithFormat(info.format);
        auto resource = std::make_shared<ImageResource>(
            cacheName, decodedData, info.width, info.height, info.format);
        callback(
            requestId,
            std::nullopt,
            std::nullopt,
            std::move(resource),
            std::nullopt);
      } else {
        callback(
            requestId,
            std::nullopt,
            std::nullopt,
            nullptr,
            std::string("Failed to parse image from decoded data"));
      }
    } else if (targetType == "sound") {
      std::string fileName = std::to_string(DIdentifierCreate()) + ".wav";
      auto resource = std::make_shared<SoundResource>(fileName, decodedData);
      callback(
          requestId,
          std::nullopt,
          std::nullopt,
          std::move(resource),
          std::nullopt);
    } else if (targetType == "video") {
      std::string fileName = std::to_string(DIdentifierCreate()) + ".mp4";
      auto resource = std::make_shared<VideoResource>(fileName, decodedData);
      callback(
          requestId,
          std::nullopt,
          std::nullopt,
          std::move(resource),
          std::nullopt);
    } else {
      callback(
          requestId,
          std::nullopt,
          std::nullopt,
          nullptr,
          std::string("Unsupported target type: " + targetType));
    }
  });

  return requestId;
}

void Base64Provider::cancelRequest(ID requestId) {
  std::lock_guard<std::mutex> lock(cancelMutex_);
  cancelledIds_.insert(requestId);
}

} // namespace diamond::engine
