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

#include "Base64EncodeSharedAsyncPromise.h"

#include <memory>
#include <utility>

#include <diamond/DEReport/DEReport.h>
#include <diamond/foundation/resource_file.h>
#include <folly/base64.h>

namespace diamond::engine {
Base64EncodeSharedAsyncPromise::Base64EncodeSharedAsyncPromise(
    const std::shared_ptr<const SharedAsyncPromiseKey>& key,
    Type type,
    Value dataToEncode,
    std::shared_ptr<ResourceFile> resourceToEncode)
    : SharedAsyncPromise(key),
      type_(type),
      dataToEncode_(std::move(dataToEncode)),
      resourceToEncode_(std::move(resourceToEncode)) {}

void Base64EncodeSharedAsyncPromise::initialize(void) {
  // Make sure that result is defaulted.
  encodedValue_ = Value::defaultValue(Type::STRING);

  // Schedule the decode phase async.
  co_withExecutor(folly::getGlobalCPUExecutor(), asyncEncode()).start();
}

static std::string _resourceFileToBase64Str(
    const std::shared_ptr<ResourceFile>& resourceFile) {
  if (resourceFile) {
    const std::vector<uint8_t>& fileData = resourceFile->data;
    if (!fileData.empty()) {
      return folly::base64Encode(
          std::string_view(reinterpret_cast<const char*>(fileData.data()), fileData.size()));
    }
  }
  return "";
}

folly::coro::Task<void> Base64EncodeSharedAsyncPromise::asyncEncode(void) {
  switch (type_) {
    case Type::UNSTRUCTURED: {
      const auto uu = dataToEncode_.asUnstructuredRefOrCopy();
      const std::string unstructuredString = uu.unstructured.asPrettyString();
      std::string str = folly::base64Encode(
          std::string_view(reinterpret_cast<const char*>(unstructuredString.data()), unstructuredString.size()));
      encodedValue_ = Value(std::move(str));
      resolveWithState(SharedAsyncPromiseState::COMPLETED);
      break;
    }

    case Type::STRING: {
      const std::string dataAsString = (std::string)dataToEncode_;
      std::string str = folly::base64Encode(
          std::string_view(reinterpret_cast<const char*>(dataAsString.data()), dataAsString.size()));
      encodedValue_ = Value(std::move(str));
      resolveWithState(SharedAsyncPromiseState::COMPLETED);
      break;
    }

    case Type::IMAGE:
    case Type::SOUND: {
      std::string str = _resourceFileToBase64Str(resourceToEncode_);
      encodedValue_ = Value(std::move(str));
      resolveWithState(SharedAsyncPromiseState::COMPLETED);
      break;
    }

    case Type::RAW_DATA: {
      auto rawData = static_cast<RawData>(dataToEncode_);
      std::string str = folly::base64Encode(
          std::string_view(reinterpret_cast<const char*>(rawData.getData()), rawData.getLength()));
      encodedValue_ = Value(std::move(str));
      resolveWithState(SharedAsyncPromiseState::COMPLETED);
      break;
    }

    case Type::FLOAT:
    case Type::VEC2:
    case Type::VEC3:
    case Type::VEC4:
    case Type::BOOLEAN:
    case Type::INTEGER:
    case Type::VIDEO:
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
      DEReportMustFix("Invalid variant type option for base64 encode patch.");
      break;
  }

  co_return;
}

const Value& Base64EncodeSharedAsyncPromise::encodedValue(void) const {
  return encodedValue_;
}
} // namespace diamond::engine
