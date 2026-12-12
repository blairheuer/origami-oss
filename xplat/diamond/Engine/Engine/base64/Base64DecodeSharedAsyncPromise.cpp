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

#include "Base64DecodeSharedAsyncPromise.h"

#include <memory>
#include <utility>

#include <diamond/DEReport/DEReport.h>
#include <diamond/core/didentifier.h>
#include <diamond/foundation/ImageResource.h>
#include <diamond/foundation/SoundResource.h>
#include <diamond/foundation/VideoResource.h>
#include <diamond/foundation/resource_file.h>
#include <diamond/foundation/unstructured_parser.h>
#include <diamond/image/ImageUtils.h>
#include <folly/base64.h>

namespace diamond::engine {
Base64DecodeSharedAsyncPromise::Base64DecodeSharedAsyncPromise(
    const std::shared_ptr<const SharedAsyncPromiseKey>& key,
    Type type,
    std::string base64String)
    : SharedAsyncPromise(key),
      type_(type),
      base64String_(std::move(base64String)) {}

void Base64DecodeSharedAsyncPromise::initialize(void) {
  // Make sure that our decoded value is defaulted for this type.
  decodedValue_ = Value::defaultValue(type_);

  // Schedule the decode phase async.
  co_withExecutor(folly::getGlobalCPUExecutor(), asyncDecode()).start();
}

folly::coro::Task<void> Base64DecodeSharedAsyncPromise::asyncDecode(void) {
  std::string decodedData;
  try {
    decodedData = folly::base64Decode(base64String_);
  } catch (const folly::base64_decode_error&) {
    // If this throws, we will just have an empty string and return an error.
  }
  if (decodedData.empty()) {
    resolveWithState(SharedAsyncPromiseState::ERROR);
    co_return;
  }

  switch (type_) {
    case Type::UNSTRUCTURED: {
      std::optional<Unstructured> parsed = parseJSONToUnstructured(decodedData);
      if (parsed.has_value()) {
        decodedValue_ = Value(std::move(*parsed));
        resolveWithState(SharedAsyncPromiseState::COMPLETED);
      } else {
        decodedValue_ = Unstructured::empty();
        resolveWithState(SharedAsyncPromiseState::ERROR);
      }

      break;
    }

    case Type::STRING: {
      decodedValue_ = Value(std::move(decodedData));
      resolveWithState(SharedAsyncPromiseState::COMPLETED);
      break;
    }

    case Type::IMAGE: {
      const auto info = image::imageInfoFromData(
          (unsigned char*)decodedData.data(), decodedData.size());

      if (image::isImageInfoValid(info)) {
        const std::string cacheName =
            image::generateUniqueImageNameWithFormat(info.format);
        decodedResource_ = std::make_shared<ImageResource>(
            cacheName, decodedData, info.width, info.height, info.format);
        resolveWithState(SharedAsyncPromiseState::COMPLETED);
      } else {
        resolveWithState(SharedAsyncPromiseState::ERROR);
      }
      break;
    }

    case Type::SOUND: {
      // The extension doesn't really matter much, the underlying file can be
      // mp3 or anything else and it would work. In the future we could do as
      // with the image, and trying to read the file at this stage to determine
      // correctly the parameters. but for the most part we ignore these
      // parameters so there's no much point in having them right.
      std::string fileName = std::to_string(DIdentifierCreate()) + ".wav";
      decodedResource_ = std::make_shared<SoundResource>(fileName, decodedData);
      resolveWithState(SharedAsyncPromiseState::COMPLETED);
      break;
    }

    case Type::VIDEO: {
      // Same as with sound, extension is not really important, nevertheless the
      // most common is mp4
      std::string fileName = std::to_string(DIdentifierCreate()) + ".mp4";
      decodedResource_ = std::make_shared<VideoResource>(fileName, decodedData);
      resolveWithState(SharedAsyncPromiseState::COMPLETED);
      break;
    }

    case Type::RAW_DATA: {
      decodedValue_ = Value(RawData(
          folly::IOBuf::copyBuffer(
              (uint8_t*)decodedData.data(), decodedData.size())));
      resolveWithState(SharedAsyncPromiseState::COMPLETED);
      break;
    }

    case Type::FLOAT:
    case Type::VEC2:
    case Type::VEC3:
    case Type::VEC4:
    case Type::BOOLEAN:
    case Type::INTEGER:
    case Type::PATH:
    case Type::DATAFILE:
    case Type::SCRIPT:
    case Type::DIMENSION:
    case Type::DIMENSION_VEC2:
    case Type::TEXT_ATTRIBUTES:
    case Type::SPACING:
    case Type::SPACING_VEC2:
    case Type::KEYFRAMES:
    case Type::PHOTO_LIBRARY_ASSET:
    case Type::PATCH_INDEX_PATH:
    case Type::SPARK_EFFECT:
    case Type::LOTTIE_ANIMATION:
    case Type::LAYER_EFFECTS:
    case Type::MODEL_3D:
    case Type::COLOR:
      DEReportMustFix("Invalid variant type option for base64 decode patch.");
      break;
  }

  co_return;
}

const Value& Base64DecodeSharedAsyncPromise::decodedValue(void) const {
  return decodedValue_;
}

const std::shared_ptr<Resource>&
Base64DecodeSharedAsyncPromise::decodedResource(void) const {
  return decodedResource_;
}
} // namespace diamond::engine
