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

#include "NetworkRequestSharedAsyncPromise.h"

#include <memory>
#include <mutex>
#include <optional>
#include <utility>

#include <PreferencesEngine/Preferences.h>
#include <diamond/core/didentifier.h>
#include <diamond/core/url.h>
#include <diamond/foundation/ImageResource.h>
#include <diamond/foundation/Model3DResource.h>
#include <diamond/foundation/SoundResource.h>
#include <diamond/foundation/VideoResource.h>
#include <diamond/foundation/unstructured_parser.h>
#include <diamond/image/ImageUtils.h>
#include <diamond/network/INetworkRequestManager.h>
#include <diamond/network/NetworkUtils.h>
#include <diamond/utils/string.h>

namespace diamond::engine {
static std::vector<uint8_t> emptyFileData = {};

NetworkRequestSharedAsyncPromise::NetworkRequestSharedAsyncPromise(
    const std::shared_ptr<const SharedAsyncPromiseKey>& key,
    Type type,
    diamond::network::HTTPRequestMethod method,
    diamond::network::HTTPRequestContentType contentType,
    std::string url,
    Unstructured getParams,
    Unstructured body,
    diamond::network::NetworkRequestFiles files,
    std::shared_ptr<diamond::network::INetworkRequestManager>
        networkRequestManager,
    std::shared_ptr<IPatchEvaluationContextResourceManager> resourceManager,
    Unstructured requestHeaders,
    const bool disableTimeout,
    const bool ExpectGraphQLStreamResponse)
    : SharedAsyncPromise(key),
      type_(type),
      method_(method),
      contentType_(contentType),
      url_(std::move(url)),
      getParams_(getParams),
      body_(body),
      files_(std::move(files)),
      networkRequestManager_(std::move(networkRequestManager)),
      resourceManager_(std::move(resourceManager)),
      requestHeaders_(requestHeaders),
      disableTimeout_(disableTimeout),
      ExpectGraphQLStreamResponse_(ExpectGraphQLStreamResponse) {}

void NetworkRequestSharedAsyncPromise::initialize(void) {
  // We need to grab a weak pointer to ourself to capture in the callback
  // so that we can make sure that we still exist when this finishes to be
  // called back on.
  std::weak_ptr<NetworkRequestSharedAsyncPromise> weakPtrToThis =
      weak_from_this();

  requestID_ = networkRequestManager_->makeRequest(
      method_,
      contentType_,
      url_,
      getParams_,
      body_,
      files_,
      [weakPtrToThis](
          const ID resourceID) -> diamond::network::NetworkRequestFileInfo {
        if (auto sharePtrToThis = weakPtrToThis.lock()) {
          const auto& resourceManager = sharePtrToThis->resourceManager_;
          return {
              .fileName = resourceManager->fileNameForResourceID(resourceID),
              .data = resourceManager->dataForResourceID(resourceID),
          };
        }
        return {
            .data = emptyFileData,
        };
      },
      [weakPtrToThis](const ID resourceID) -> bool {
        if (auto sharePtrToThis = weakPtrToThis.lock()) {
          return sharePtrToThis->resourceManager_->resourceExistsForID(
              resourceID);
        }
        return false;
      },
      resourceManager_->urlCacheDirectory(),
      requestHeaders_,
      disableTimeout_,
      [weakPtrToThis](
          const ID requestID,
          const unsigned char* responseDataBytes,
          const size_t responseDataLength,
          std::optional<Unstructured> responseError,
          std::optional<Unstructured> responseHeaders,
          std::optional<ID> cachedResourceId,
          const bool isEOM) {
        if (auto sharePtrToThis = weakPtrToThis.lock()) {
          sharePtrToThis->handleResponse(
              requestID,
              responseDataBytes,
              responseDataLength,
              responseError,
              responseHeaders,
              cachedResourceId,
              isEOM);
        }
      },
      ExpectGraphQLStreamResponse_);
}

static SharedAsyncPromiseState _stateForError(
    const std::optional<Unstructured>& error) {
  return error.has_value() ? SharedAsyncPromiseState::ERROR
                           : SharedAsyncPromiseState::COMPLETED;
}

void NetworkRequestSharedAsyncPromise::handleResponse(
    const ID requestID,
    const unsigned char* responseDataBytes,
    const size_t responseDataLength,
    std::optional<Unstructured> responseError,
    std::optional<Unstructured> responseHeaders,
    std::optional<ID> cachedResourceId,
    const bool isEOM) {
  std::lock_guard<std::recursive_mutex> lock(mutex_);

  // If we were already resolved somehow (likely cancelled) then just bail.
  if (isResolved()) {
    return;
  }

  // Set the response headers regardless of whether there was an error.
  // But only one time to keep writing it every time.
  if (!headersHaveBeenSet_) {
    responseHeaders_ = responseHeaders;
    headersHaveBeenSet_ = true;
  }

  if (isEOM) {
    partialDataHasEOM_ = true;
  }

  // Check for an error and bail if there is one.
  if (responseError.has_value()) {
    error_ = responseError.value();
  }

  // Some methods are not expected to return data, so just end here if that is
  // the case.
  if (responseDataLength == 0) {
    switch (method_) {
      case diamond::network::HTTPRequestMethod::HEAD:
      case diamond::network::HTTPRequestMethod::OPTIONS:
        resolveWithState(_stateForError(error_));
        return;

      case diamond::network::HTTPRequestMethod::GET:
      case diamond::network::HTTPRequestMethod::POST:
      case diamond::network::HTTPRequestMethod::PUT:
      case diamond::network::HTTPRequestMethod::DELETE:
      case diamond::network::HTTPRequestMethod::PATCH:
      default:
        break;
    }
  }

  // Set this if you want to cache the result for future requests for the same
  // resource.
  ID cacheResponseForResourceID = IDInvalid;

  // We support a few types of network response so see what we should *try* and
  // parse this data as
  switch (type_) {
    case Type::UNSTRUCTURED: {
      std::optional<Unstructured> parsed = std::nullopt;
      auto string = diamond::network::stringFromRequestData(
          responseDataBytes, responseDataLength);

      if (string.has_value()) {
        parsed = parseJSONToUnstructured(*string);
      }

      if (parsed.has_value()) {
        if (!isEOM) {
          std::lock_guard<std::mutex> l(resultMutex_);
          bufferedResults_.emplace(*parsed);
        } else {
          result_ = *parsed;
        }
      } else if (
          SharedAsyncPromiseState::PARTIAL_DATA == state() && isEOM &&
          responseDataLength == 0) {
        // The signal of EOM can be empty because we are no longer accumulating
        // the data for this case, and that is not an error
      } else if (!error_.has_value()) {
        error_ = "Unknown error decoding JSON response.";
      }
      break;
    }

    case Type::IMAGE: {
      // We have a cached copy of this, so just return as we will have already
      // stored this.
      if (cachedResourceId.has_value()) {
        result_ = Value::Image(cachedResourceId.value());
      } else {
        std::string contentType;
        if (responseHeaders) {
          const auto& headerMap = responseHeaders->asMap();
          const auto& contentIt = headerMap.find("Content-Type");
          if (contentIt != headerMap.end()) {
            contentType = contentIt->second.asString();
          }
        }

        const auto info = image::imageInfoFromData(
            responseDataBytes, responseDataLength, contentType);

        // Always use a random name.
        // There are problems when using request.URL.absoluteString because the
        // URL name might be too big due to CDNs and extra params. But using
        // just a part like with: request.URL.path.lastPathComponent is not
        // unique enough and the cacheName must be unique otherwise we would
        // reuse a cached resource insted. because we require that uniqueness
        // anyway the best path for us is to generate a random "unique" name.
        std::string cacheName =
            image::generateUniqueImageNameWithFormat(info.format);

        // If we don't have a valid format, means the image we downloaded from
        // the internet is not a valid image Either the format is not supported
        // by Origami or it's really not an image.
        if (image::isImageInfoValid(info)) {
          resource_ = std::make_shared<ImageResource>(
              cacheName,
              responseDataBytes,
              responseDataLength,
              info.width,
              info.height,
              info.format);

          const DIdentifier identifier = DIdentifierCreate();
          result_ = Value::Image(identifier);
          cacheResponseForResourceID = identifier;
        } else if (!error_.has_value()) {
          error_ = "Unsupported image format.";
        }
      }
      break;
    }

    case Type::SOUND: {
      // We have a cached copy of this, so just return as we will have already
      // stored this.
      if (cachedResourceId.has_value()) {
        result_ = Value::Sound(cachedResourceId.value());
      } else if (responseDataLength > 0) {
        const DIdentifier identifier = DIdentifierCreate();

        // Always use a random name and assume wav format since it doesn't
        // matter.
        std::string cacheName = std::to_string(identifier) + ".wav";

        result_ = Value::Sound(identifier);
        resource_ = std::make_shared<SoundResource>(
            cacheName, responseDataBytes, responseDataLength);

        cacheResponseForResourceID = identifier;
      } else if (!error_.has_value()) {
        error_ = "Unsupported sound format.";
      }
      break;
    }

    case Type::VIDEO: {
      // We have a cached copy of this, so just return as we will have already
      // stored this.
      if (cachedResourceId.has_value()) {
        result_ = Value::Video(cachedResourceId.value());
      } else if (responseDataLength > 0) {
        const DIdentifier identifier = DIdentifierCreate();

        // Always use a random name and assume mp4 format since it doesn't
        // matter.
        std::string cacheName = std::to_string(identifier) + ".mp4";

        result_ = Value::Video(identifier);
        resource_ = std::make_shared<VideoResource>(
            cacheName, responseDataBytes, responseDataLength);

        cacheResponseForResourceID = identifier;
      } else if (!error_.has_value()) {
        error_ = "Unsupported video format.";
      }
      break;
    }

    case Type::MODEL_3D: {
      // We have a cached copy of this, so just return as we will have already
      // stored this.
      if (cachedResourceId.has_value()) {
        result_ = Value::Model3D(cachedResourceId.value());
      } else if (responseDataLength > 0) {
        const auto modelURL = diamond::url::fromString(url_);
        const auto modelFormat = modelURL.has_value()
            ? model3DFileFormatForFileName(modelURL->path())
            : Model3DFileFormat::INVALID;
        if (modelFormat == Model3DFileFormat::INVALID) {
          error_ = "Unsupported 3D model format.";
        } else {
          const DIdentifier identifier = DIdentifierCreate();
          std::string cacheName = std::to_string(identifier) + "." +
              diamond::string::file_extension(modelURL->path());

          result_ = Value::Model3D(identifier);
          resource_ = std::make_shared<Model3DResource>(
              cacheName, responseDataBytes, responseDataLength, modelFormat);

          cacheResponseForResourceID = identifier;
        }
      } else if (!error_.has_value()) {
        error_ = "Unsupported 3D model format.";
      }
      break;
    }

    case Type::STRING: {
      auto parsed = diamond::network::stringFromRequestData(
          responseDataBytes, responseDataLength);
      if (parsed.has_value()) {
        result_ = Value(*parsed);
      } else if (!error_.has_value()) {
        error_ = "Data does not represent valid UTF8 encoding.";
      }
      break;
    }

    case Type::RAW_DATA: {
      auto ioBuf =
          folly::IOBuf::copyBuffer(responseDataBytes, responseDataLength);
      auto newChunk = RawData(std::move(ioBuf));

      if (newChunk.getLength() > 0) {
        if (!isEOM) {
          std::lock_guard<std::mutex> l(resultMutex_);
          if (!bufferedResults_.empty()) {
            // audio chunks are sent faster than our frame rate, so we need to
            // accumulate them here in order to play them at the correct
            // playrate
            auto results = bufferedResults_.front();
            bufferedResults_.pop();
            auto rawData = RawData(results);
            rawData.appendWithMove(std::move(newChunk));
            bufferedResults_.emplace(Value(rawData));
          } else {
            bufferedResults_.emplace(Value(newChunk));
          }
        } else {
          result_ = Value(newChunk);
        }
      } else if (
          SharedAsyncPromiseState::PARTIAL_DATA == state() && isEOM &&
          newChunk.getLength() == 0) {
        // The signal of EOM can be empty because we are no longer accumulating
        // the data for this case, and that is not an error
      } else if (!error_.has_value()) {
        error_ = "Unknown error decoding RAW_DATA response.";
      }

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
    default:
      break;
  }

  // Just keep the promise open until we get the End of Message (EOM)
  // or if the buffered results haven't been consumed completely.
  std::lock_guard<std::mutex> l(resultMutex_);
  if (!isEOM || !bufferedResults_.empty()) {
    resolveWithState(SharedAsyncPromiseState::PARTIAL_DATA);
    return;
  }

  resolveWithState(_stateForError(error_));

  // Cache response if desired.
  if (cacheResponseForResourceID != IDInvalid) {
    networkRequestManager_->setCachedResponseForRequest(
        requestID,
        cacheResponseForResourceID,
        resourceManager_->urlCacheDirectory());
  }
}

const std::optional<Value>& NetworkRequestSharedAsyncPromise::result(
    void) const {
  return result_;
}

void NetworkRequestSharedAsyncPromise::markPartialResultAsConsumed(void) {
  std::lock_guard<std::mutex> l(resultMutex_);
  if (!bufferedResults_.empty()) {
    bufferedResults_.pop();
  }
  if (partialDataHasEOM_ && bufferedResults_.empty()) {
    // If we don't have pending partial data and we have reached the End of
    // Message then we should complete the promise.
    resolveWithState(SharedAsyncPromiseState::COMPLETED);
  }
}

std::optional<Value> NetworkRequestSharedAsyncPromise::partialResult(
    void) const {
  std::lock_guard<std::mutex> l(resultMutex_);
  if (!bufferedResults_.empty()) {
    return bufferedResults_.front();
  }
  return std::nullopt;
}

const std::shared_ptr<Resource>& NetworkRequestSharedAsyncPromise::resource(
    void) const {
  return resource_;
}

const std::optional<Unstructured>& NetworkRequestSharedAsyncPromise::error(
    void) const {
  return error_;
}

const std::optional<Unstructured>&
NetworkRequestSharedAsyncPromise::responseHeaders(void) const {
  return responseHeaders_;
}

void NetworkRequestSharedAsyncPromise::resolveWithState(
    const SharedAsyncPromiseState newState) {
  std::lock_guard<std::recursive_mutex> lock(mutex_);

  // Grab the old state so that we can know if this changed to cancelled.
  const SharedAsyncPromiseState oldState = state();

  SharedAsyncPromise::resolveWithState(newState);

  // If this was just cancelled, then cancel the request, if any.
  if (oldState != SharedAsyncPromiseState::CANCELLED &&
      state() == SharedAsyncPromiseState::CANCELLED &&
      requestID_ != IDInvalid) {
    networkRequestManager_->cancelRequest(requestID_);
    requestID_ = IDInvalid;
  }
}
} // namespace diamond::engine
