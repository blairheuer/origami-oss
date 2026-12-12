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

#include "jsi_http.h"

#include <algorithm>
#include <iterator>

#include <diamond/core/didentifier.h>
#include <diamond/core/url.h>
#include <diamond/foundation/ImageResource.h>
#include <diamond/foundation/Model3DResource.h>
#include <diamond/foundation/SoundResource.h>
#include <diamond/foundation/VideoResource.h>
#include <diamond/image/ImageUtils.h>
#include <diamond/network/INetworkRequestManager.h>
#include <diamond/utils/string.h>
#include "jsi_engine_interop.h"
#include "jsi_http_response.h"
#include "jsi_image.h"
#include "jsi_resource.h"

using namespace facebook::jsi;

namespace diamond::js {
using diamond::engine::ID;
using diamond::engine::Unstructured;

static diamond::network::HTTPRequestMethod methodFromString(
    const std::string& method) {
  if (method == "POST") {
    return diamond::network::HTTPRequestMethod::POST;
  }
  if (method == "PUT") {
    return diamond::network::HTTPRequestMethod::PUT;
  }
  if (method == "DELETE") {
    return diamond::network::HTTPRequestMethod::DELETE;
  }
  if (method == "PATCH") {
    return diamond::network::HTTPRequestMethod::PATCH;
  }
  if (method == "HEAD") {
    return diamond::network::HTTPRequestMethod::HEAD;
  }
  if (method == "OPTIONS") {
    return diamond::network::HTTPRequestMethod::OPTIONS;
  }
  return diamond::network::HTTPRequestMethod::GET;
}

static diamond::network::HTTPRequestContentType contentTypeFromString(
    const std::string& contentType) {
  if (contentType == "json") {
    return diamond::network::HTTPRequestContentType::APPLICATION_JSON;
  }
  if (contentType == "formData") {
    return diamond::network::HTTPRequestContentType::MULTIPART_FORM_DATA;
  }
  return diamond::network::HTTPRequestContentType::AUTO;
}

/// Parses the optional third argument (opts) from Http.request().
/// Extracts headers, urlParameters, body, contentType, disableTimeout,
/// graphqlStream, responseType, and onData into the provided references.
static void parseRequestOptions(
    Runtime& rt,
    const Value* args,
    size_t count,
    Unstructured& outHeaders,
    Unstructured& outUrlParameters,
    Unstructured& outBody,
    diamond::network::HTTPRequestContentType& outContentType,
    bool& outDisableTimeout,
    bool& outGraphqlStream,
    std::string& outResponseType,
    std::optional<Function>& outOnData) {
  if (count < 3 || !args[2].isObject()) {
    return;
  }

  auto opts = args[2].getObject(rt);

  // opts.headers
  auto headersProp = opts.getProperty(rt, "headers");
  if (!headersProp.isUndefined() && !headersProp.isNull()) {
    outHeaders = jsiValueToUnstructured(headersProp, rt);
  }

  // opts.urlParameters
  auto urlParamsProp = opts.getProperty(rt, "urlParameters");
  if (!urlParamsProp.isUndefined() && !urlParamsProp.isNull()) {
    outUrlParameters = jsiValueToUnstructured(urlParamsProp, rt);
  }

  // opts.body — can be a string, object, or ArrayBuffer
  auto bodyProp = opts.getProperty(rt, "body");
  if (!bodyProp.isUndefined() && !bodyProp.isNull()) {
    outBody = jsiValueToUnstructured(bodyProp, rt);
  }

  // opts.contentType — "auto", "json", "formData"
  auto contentTypeProp = opts.getProperty(rt, "contentType");
  if (contentTypeProp.isString()) {
    outContentType =
        contentTypeFromString(contentTypeProp.getString(rt).utf8(rt));
  }

  // opts.disableTimeout
  auto disableTimeoutProp = opts.getProperty(rt, "disableTimeout");
  if (disableTimeoutProp.isBool()) {
    outDisableTimeout = disableTimeoutProp.getBool();
  }

  // opts.graphqlStream
  auto graphqlStreamProp = opts.getProperty(rt, "graphqlStream");
  if (graphqlStreamProp.isBool()) {
    outGraphqlStream = graphqlStreamProp.getBool();
  }

  // opts.responseType — "text", "json", "raw", "image", "video", "sound",
  // "3dmodel"
  auto responseTypeProp = opts.getProperty(rt, "responseType");
  if (responseTypeProp.isString()) {
    outResponseType = responseTypeProp.getString(rt).utf8(rt);
  }

  // opts.onData — streaming callback function
  auto onDataProp = opts.getProperty(rt, "onData");
  if (onDataProp.isObject() && onDataProp.getObject(rt).isFunction(rt)) {
    outOnData = onDataProp.getObject(rt).getFunction(rt);
  }
}

/// Walks the JS body object and extracts any Image or JSIResource host objects
/// into the files map and fileDataMap. Replaces extracted values with
/// placeholder strings in the returned Unstructured so the body can still be
/// serialized. Keys use dot-notation for nested maps and bracket notation for
/// arrays (e.g. "profile.avatar", "images[0]").
static void extractResourcesFromJSBody(
    Runtime& rt,
    const Object& obj,
    const std::string& keyPrefix,
    diamond::network::NetworkRequestFiles& files,
    std::shared_ptr<std::unordered_map<ID, JSHttpManager::ExtractedFileData>>&
        fileDataMap) {
  auto propNames = obj.getPropertyNames(rt);
  const size_t length = propNames.length(rt);

  for (size_t i = 0; i < length; i++) {
    const std::string propName =
        propNames.getValueAtIndex(rt, i).asString(rt).utf8(rt);
    auto val = obj.getProperty(rt, propName.c_str());

    const std::string fullKey =
        keyPrefix.empty() ? propName : keyPrefix + "." + propName;

    if (val.isObject()) {
      auto valObj = val.getObject(rt);
      if (valObj.isHostObject(rt)) {
        auto hostObj = valObj.asHostObject(rt);

        // Check for js::Image host object
        auto img = std::dynamic_pointer_cast<js::Image>(hostObj);
        if (img && img->imageResource()) {
          const ID resourceId = img->resourceID();
          const auto& file = img->imageResource()->file();
          if (file) {
            files[fullKey] = resourceId;
            (*fileDataMap)[resourceId] = JSHttpManager::ExtractedFileData{
                .fileName = file->cacheFileName,
                .data = file->data,
            };
          }
          continue;
        }

        // Check for JSIResource host object
        auto res = std::dynamic_pointer_cast<JSIResource>(hostObj);
        if (res && res->resource()) {
          const ID resourceId = res->resourceID();
          const auto& file = res->resource()->file();
          if (file) {
            files[fullKey] = resourceId;
            (*fileDataMap)[resourceId] = JSHttpManager::ExtractedFileData{
                .fileName = file->cacheFileName,
                .data = file->data,
            };
          }
          continue;
        }
      } else if (valObj.isArray(rt)) {
        // Recurse into arrays
        auto arr = valObj.asArray(rt);
        const size_t arrLen = arr.length(rt);
        for (size_t j = 0; j < arrLen; j++) {
          auto elem = arr.getValueAtIndex(rt, j);
          const std::string arrKey = fullKey + "[" + std::to_string(j) + "]";
          if (elem.isObject()) {
            auto elemObj = elem.getObject(rt);
            if (elemObj.isHostObject(rt)) {
              auto hostObj = elemObj.asHostObject(rt);
              auto img = std::dynamic_pointer_cast<js::Image>(hostObj);
              if (img && img->imageResource()) {
                const ID resourceId = img->resourceID();
                const auto& file = img->imageResource()->file();
                if (file) {
                  files[arrKey] = resourceId;
                  (*fileDataMap)[resourceId] = JSHttpManager::ExtractedFileData{
                      .fileName = file->cacheFileName,
                      .data = file->data,
                  };
                }
                continue;
              }
              auto res = std::dynamic_pointer_cast<JSIResource>(hostObj);
              if (res && res->resource()) {
                const ID resourceId = res->resourceID();
                const auto& file = res->resource()->file();
                if (file) {
                  files[arrKey] = resourceId;
                  (*fileDataMap)[resourceId] = JSHttpManager::ExtractedFileData{
                      .fileName = file->cacheFileName,
                      .data = file->data,
                  };
                }
                continue;
              }
            } else {
              // Recurse into nested objects within arrays
              extractResourcesFromJSBody(
                  rt, elemObj, arrKey, files, fileDataMap);
            }
          }
        }
      } else {
        // Recurse into nested plain objects
        extractResourcesFromJSBody(rt, valObj, fullKey, files, fileDataMap);
      }
    }
  }
}

void JSHttpManager::installOnRuntime(Runtime& rt) {
  auto self = this;

  // Http.request(method, url) -> Promise
  auto requestFn = Function::createFromHostFunction(
      rt,
      PropNameID::forAscii(rt, "request"),
      2,
      [self](
          Runtime& rt, const Value&, const Value* args, size_t count) -> Value {
        if (count < 2 || !args[0].isString() || !args[1].isString()) {
          return Value::undefined();
        }

        if (!self->networkRequestManager_) {
          return Value::undefined();
        }

        const std::string method = args[0].getString(rt).utf8(rt);
        std::string url = args[1].getString(rt).utf8(rt);

        // Parse optional third argument (opts)
        Unstructured headers = Unstructured(Unstructured::Map());
        Unstructured urlParameters = Unstructured(Unstructured::Map());
        Unstructured body = Unstructured(Unstructured::Map());
        auto contentType = diamond::network::HTTPRequestContentType::AUTO;
        bool disableTimeout = false;
        bool graphqlStream = false;
        std::string responseType;
        std::optional<Function> onData;

        parseRequestOptions(
            rt,
            args,
            count,
            headers,
            urlParameters,
            body,
            contentType,
            disableTimeout,
            graphqlStream,
            responseType,
            onData);

        // Extract resource host objects from the JS body before converting
        // to Unstructured. This is needed for multipart/form-data requests
        // where Image or JSIResource objects in the body should be sent as
        // file parts.
        diamond::network::NetworkRequestFiles files;
        auto fileDataMap =
            std::make_shared<std::unordered_map<ID, ExtractedFileData>>();

        if (count >= 3 && args[2].isObject() &&
            contentType ==
                diamond::network::HTTPRequestContentType::MULTIPART_FORM_DATA) {
          auto opts = args[2].getObject(rt);
          auto bodyProp = opts.getProperty(rt, "body");
          if (bodyProp.isObject()) {
            auto bodyObj = bodyProp.getObject(rt);
            extractResourcesFromJSBody(rt, bodyObj, "", files, fileDataMap);
          }
        }

        // Build fileInfoFn and fileExistsFn callbacks.
        auto fileInfoFn = [fileDataMap](const ID resourceId)
            -> diamond::network::NetworkRequestFileInfo {
          auto it = fileDataMap->find(resourceId);
          if (it != fileDataMap->end()) {
            return {
                .fileName = it->second.fileName,
                .data = it->second.data,
            };
          }
          static std::vector<uint8_t> emptyData;
          return {.data = emptyData};
        };

        auto fileExistsFn = [fileDataMap](const ID resourceId) -> bool {
          return fileDataMap->find(resourceId) != fileDataMap->end();
        };

        // Create the JS Promise and capture resolve/reject.
        std::optional<Function> resolve;
        std::optional<Function> reject;

        auto executor = Function::createFromHostFunction(
            rt,
            PropNameID::forAscii(rt, ""),
            2,
            [&resolve, &reject](
                Runtime& rt, const Value&, const Value* args, size_t) -> Value {
              resolve = args[0].getObject(rt).getFunction(rt);
              reject = args[1].getObject(rt).getFunction(rt);
              return Value::undefined();
            });

        auto promiseCtor = rt.global().getPropertyAsFunction(rt, "Promise");
        auto jsPromise = promiseCtor.callAsConstructor(rt, executor);

        // Dispatch the network request. The callback fires on a
        // background thread and pushes to our thread-safe queue.
        const ID requestId = self->networkRequestManager_->makeRequest(
            methodFromString(method),
            contentType,
            url,
            urlParameters,
            body,
            files,
            fileInfoFn,
            fileExistsFn,
            self->urlCacheDirectory_,
            headers,
            disableTimeout,
            [self](
                const ID actualRequestId,
                const unsigned char* responseDataBytes,
                const size_t responseDataLength,
                std::optional<Unstructured> responseError,
                std::optional<Unstructured> responseHeaders,
                std::optional<ID>,
                const bool isEOM) mutable {
              std::vector<uint8_t> data;
              if (responseDataBytes && responseDataLength > 0) {
                data.assign(
                    responseDataBytes, responseDataBytes + responseDataLength);
              }

              std::lock_guard<std::mutex> lock(self->completedMutex_);
              self->completedResults_.push_back(
                  CompletedHttpResult{
                      .requestId = actualRequestId,
                      .data = std::move(data),
                      .error = std::move(responseError),
                      .headers = std::move(responseHeaders),
                      .isEOM = isEOM,
                  });
            },
            graphqlStream);

        // Store the pending request with its resolve/reject and response type.
        self->pendingRequests_.emplace_back(
            requestId,
            self->currentPatchIdentifier_,
            self->currentLoopIndex_,
            std::move(*resolve),
            std::move(*reject),
            std::move(url),
            std::move(responseType),
            std::move(onData));

        // Add a .cancel() method to the returned Promise object so callers
        // can abort in-flight requests.
        auto promiseObj = jsPromise.getObject(rt);
        auto cancelFn = Function::createFromHostFunction(
            rt,
            PropNameID::forAscii(rt, "cancel"),
            0,
            [self, requestId](
                Runtime& rt, const Value&, const Value*, size_t) -> Value {
              self->cancelRequest(requestId, rt);
              return Value::undefined();
            });
        promiseObj.setProperty(rt, "cancel", cancelFn);

        return Value(rt, promiseObj);
      });

  // Create the Http global object with the request method.
  auto httpObject = Object(rt);
  httpObject.setProperty(rt, "request", requestFn);

  // Install convenience methods that delegate to Http.request().
  // These are implemented in JS to keep the C++ layer thin and avoid
  // duplicating the request logic.
  rt.global().setProperty(rt, "Http", httpObject);
  rt.evaluateJavaScript(
      std::make_unique<StringBuffer>(
          "Http.get = function(url, opts) {"
          "  return Http.request('GET', url, opts);"
          "};"
          "Http.post = function(url, opts) {"
          "  return Http.request('POST', url, opts);"
          "};"
          "Http.getJson = function(url, opts) {"
          "  return Http.request('GET', url, opts).then(function(r) {"
          "    return r.json();"
          "  });"
          "};"
          "Http.postJson = function(url, data, opts) {"
          "  opts = opts || {};"
          "  opts.body = data;"
          "  opts.contentType = opts.contentType || 'json';"
          "  return Http.request('POST', url, opts).then(function(r) {"
          "    return r.json();"
          "  });"
          "};"),
      "");
}

void JSHttpManager::drain(
    Runtime& rt,
    const DIdentifier patchIdentifier,
    const std::function<void(diamond::engine::LoopIndex)>& setLoopIndex) {
  // Move completed results out of the mutex-protected vector.
  std::vector<CompletedHttpResult> results;
  {
    std::lock_guard<std::mutex> lock(completedMutex_);
    results.swap(completedResults_);
  }

  if (results.empty()) {
    return;
  }

  std::vector<CompletedHttpResult> deferredResults;
  for (auto& result : results) {
    auto it = std::find_if(
        pendingRequests_.begin(),
        pendingRequests_.end(),
        [&result](const PendingHttpRequest& req) {
          return req.requestId == result.requestId;
        });

    if (it == pendingRequests_.end()) {
      continue;
    }

    if (it->patchIdentifier != patchIdentifier) {
      deferredResults.push_back(std::move(result));
      continue;
    }

    setCurrentExecutionContext(it->patchIdentifier, it->loopIndex);
    setLoopIndex(it->loopIndex);

    // Streaming chunk (not end-of-message): call onData if provided.
    if (!result.isEOM && !result.error.has_value()) {
      if (it->onData.has_value() && !result.data.empty()) {
        // Try to parse as JSON; if it fails, pass as string.
        std::string text(result.data.begin(), result.data.end());
        bool parsedAsJson = false;
        Value chunkValue = String::createFromUtf8(rt, text);
        try {
          auto jsonObj = rt.global().getProperty(rt, "JSON").getObject(rt);
          auto parseFn = jsonObj.getPropertyAsFunction(rt, "parse");
          chunkValue = parseFn.call(rt, String::createFromUtf8(rt, text));
          parsedAsJson = true;
        } catch (...) {
          // JSON parse failed — chunkValue remains the raw string.
        }
        (void)parsedAsJson;
        it->onData->call(rt, std::move(chunkValue));
        rt.drainMicrotasks();
      }
      // Don't remove the pending request — more chunks may come.
      continue;
    }

    if (result.error.has_value()) {
      // Reject with error message.
      const std::string errorMsg = result.error->asString();
      it->reject.call(rt, String::createFromUtf8(rt, errorMsg));
    } else if (it->responseType == "raw") {
      // Resolve with ArrayBuffer containing raw bytes.
      auto buffer =
          rt.global()
              .getPropertyAsFunction(rt, "ArrayBuffer")
              .callAsConstructor(rt, static_cast<int>(result.data.size()));
      auto arrayBuffer = buffer.getObject(rt).getArrayBuffer(rt);
      if (!result.data.empty()) {
        std::memcpy(
            arrayBuffer.data(rt), result.data.data(), result.data.size());
      }
      it->resolve.call(rt, std::move(buffer));
    } else if (it->responseType == "image") {
      // Create ImageResource from response bytes.

      std::string contentType;
      if (result.headers.has_value()) {
        const auto& headerMap = result.headers->asMap();
        const auto& contentIt = headerMap.find("Content-Type");
        if (contentIt != headerMap.end()) {
          contentType = contentIt->second.asString();
        }
      }

      auto info = diamond::image::imageInfoFromData(
          result.data.data(), result.data.size(), contentType);
      if (!diamond::image::isImageInfoValid(info)) {
        it->reject.call(
            rt,
            String::createFromUtf8(
                rt, "Failed to parse image from response data"));
      } else {
        auto cacheName =
            diamond::image::generateUniqueImageNameWithFormat(info.format);
        auto imageResource = std::make_shared<const engine::ImageResource>(
            cacheName,
            result.data.data(),
            result.data.size(),
            info.width,
            info.height,
            info.format);
        const DIdentifier resourceId = DIdentifierCreate();
        auto resource =
            std::make_shared<JSIResource>(resourceId, "image", imageResource);
        it->resolve.call(
            rt, Object::createFromHostObject(rt, std::move(resource)));
      }
    } else if (it->responseType == "video") {
      auto cacheName = std::to_string(DIdentifierCreate()) + ".mp4";
      auto videoResource = std::make_shared<const engine::VideoResource>(
          cacheName, result.data.data(), result.data.size());
      const DIdentifier resourceId = DIdentifierCreate();
      auto resource =
          std::make_shared<JSIResource>(resourceId, "video", videoResource);
      it->resolve.call(
          rt, Object::createFromHostObject(rt, std::move(resource)));
    } else if (it->responseType == "sound") {
      auto cacheName = std::to_string(DIdentifierCreate()) + ".wav";
      auto soundResource = std::make_shared<const engine::SoundResource>(
          cacheName, result.data.data(), result.data.size());
      const DIdentifier resourceId = DIdentifierCreate();
      auto resource =
          std::make_shared<JSIResource>(resourceId, "sound", soundResource);
      it->resolve.call(
          rt, Object::createFromHostObject(rt, std::move(resource)));
    } else if (it->responseType == "3dmodel") {
      const auto modelURL = diamond::url::fromString(it->url);
      const auto modelFormat = modelURL.has_value()
          ? engine::model3DFileFormatForFileName(modelURL->path())
          : engine::Model3DFileFormat::INVALID;
      if (modelFormat == engine::Model3DFileFormat::INVALID) {
        it->reject.call(
            rt, String::createFromUtf8(rt, "Unsupported 3D model format."));
      } else {
        auto cacheName = std::to_string(DIdentifierCreate()) + "." +
            diamond::string::file_extension(modelURL->path());
        auto modelResource = std::make_shared<const engine::Model3DResource>(
            cacheName, result.data.data(), result.data.size(), modelFormat);
        const DIdentifier resourceId = DIdentifierCreate();
        auto resource =
            std::make_shared<JSIResource>(resourceId, "3dmodel", modelResource);
        it->resolve.call(
            rt, Object::createFromHostObject(rt, std::move(resource)));
      }
    } else {
      // Default: resolve with HttpResponse host object.
      auto response = std::make_shared<HttpResponse>(
          std::move(result.data), std::move(result.headers), true);
      it->resolve.call(
          rt, Object::createFromHostObject(rt, std::move(response)));
    }

    // Remove the pending request before running user continuations.
    pendingRequests_.erase(it);
    rt.drainMicrotasks();
  }

  if (!deferredResults.empty()) {
    std::lock_guard<std::mutex> lock(completedMutex_);
    deferredResults.insert(
        deferredResults.end(),
        std::make_move_iterator(completedResults_.begin()),
        std::make_move_iterator(completedResults_.end()));
    completedResults_.swap(deferredResults);
  }
}

bool JSHttpManager::hasPendingRequests() const {
  return !pendingRequests_.empty();
}

bool JSHttpManager::hasPendingRequests(
    const DIdentifier patchIdentifier) const {
  return std::any_of(
      pendingRequests_.begin(),
      pendingRequests_.end(),
      [patchIdentifier](const PendingHttpRequest& request) {
        return request.patchIdentifier == patchIdentifier;
      });
}

void JSHttpManager::setCurrentExecutionContext(
    const DIdentifier patchIdentifier,
    const diamond::engine::LoopIndex loopIndex) {
  currentPatchIdentifier_ = patchIdentifier;
  currentLoopIndex_ = loopIndex;
}

void JSHttpManager::cancelAll() {
  if (networkRequestManager_) {
    for (const auto& pending : pendingRequests_) {
      networkRequestManager_->cancelRequest(pending.requestId);
    }
  }
  pendingRequests_.clear();

  std::lock_guard<std::mutex> lock(completedMutex_);
  completedResults_.clear();
}

void JSHttpManager::setNetworkRequestManager(
    std::shared_ptr<diamond::network::INetworkRequestManager> manager) {
  networkRequestManager_ = std::move(manager);
}

void JSHttpManager::cancelRequest(ID requestId, Runtime& rt) {
  if (networkRequestManager_) {
    networkRequestManager_->cancelRequest(requestId);
  }

  auto it = std::find_if(
      pendingRequests_.begin(),
      pendingRequests_.end(),
      [requestId](const PendingHttpRequest& req) {
        return req.requestId == requestId;
      });

  if (it != pendingRequests_.end()) {
    it->reject.call(rt, String::createFromUtf8(rt, "Request cancelled"));
    pendingRequests_.erase(it);
  }
}

void JSHttpManager::setUrlCacheDirectory(const std::string& dir) {
  urlCacheDirectory_ = dir;
}

} // namespace diamond::js
