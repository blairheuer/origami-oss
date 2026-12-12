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

#include <diamond/networkRequestService/HttpTypes.h>
#include "NetworkRequestManager.h"

#include <PreferencesEngine/Preferences.h>

#include <diamond/DEReport/DEReport.h>
#include <diamond/core/didentifier.h>
#include <diamond/core/url.h>
#include <diamond/network/NetworkUtils.h>
#include <diamond/networkRequestManager/NetworkRequestInputs.h>
#include <diamond/networkRequestService/NetworkRequestServiceProvider.h>
#include <diamond/unicode/text_utils.h>
#include <diamond/unicode/u32_utils.h>
#include <diamond/utils/hash.h>
#include <diamond/utils/string.h>
#include <folly/MapUtil.h>
#include <folly/container/F14Map.h>
#include <folly/io/IOBuf.h>

namespace diamond::network {
using diamond::engine::ID;
using diamond::engine::IDInvalid;
using diamond::engine::Unstructured;

// This is a random string used by multipart/form-data to indicate boundaries.
static const std::string kMultiTypeFormDataBoundary =
    "tueinrvdujbirienegrlcirunudivekbfclnrtkgvigldgl";

#pragma mark - RateLimiter

/// Whether to rate limit
static bool _shouldRateLimitFacebookGraph(void) {
  return true;
}

/// Returns a RateLimiter configured based on this build.
static diamond::RateLimiter _makeFacebookGraphRateLimiter(void) {
  size_t maxCallsInTimeWindow = 0;
  std::chrono::seconds timeWindowInSeconds = std::chrono::seconds::zero();
  if (_shouldRateLimitFacebookGraph()) {
    maxCallsInTimeWindow =
        diamond::engine::preferences::facebookGraphRequestRateLimitMax();
    timeWindowInSeconds = std::chrono::seconds(
        diamond::engine::preferences::facebookGraphRequestRateLimitWindow());
  }
  return diamond::RateLimiter(maxCallsInTimeWindow, timeWindowInSeconds);
}

#pragma mark - NetworkRequestManager

NetworkRequestManager::NetworkRequestManager(
    std::shared_ptr<diamond::engine::INetworkRequestManagerEngineConfig>
        engineConfig)
    : engineConfig_(std::move(engineConfig)),
      facebookGraphRateLimiter_(_makeFacebookGraphRateLimiter()) {}

inline static std::optional<Unstructured> _unstructuredResponseHeaders(
    const diamond::network::HttpHeaderVec& headers) {
  if (headers.empty()) {
    return std::nullopt;
  }
  Unstructured::Map result;
  for (const auto& [key, value] : headers) {
    result[key] = value;
  }
  return result;
}

inline static std::unique_ptr<folly::IOBuf> _multipartFormDataBody(
    const Unstructured& params,
    const diamond::network::NetworkRequestFiles& files,
    const diamond::network::NetworkRequestFileInfoFn& fileInfoFn,
    std::string* error) {
  std::unique_ptr<folly::IOBuf> buffer = nullptr;

  if (!files.empty() && fileInfoFn == nullptr) {
    // The callsite for this must provide a fileInfoFn if any files specified.
    *error = "Unable to access resources for desired files to upload.";
    return nullptr;
  }

  {
    // Handle adding the params to the data.
    if (params.type() != diamond::engine::UnstructuredType::MAP) {
      if (error) {
        *error =
            "Body must be be provided a key/value map for multipart/form-data.";
      }
      return nullptr;
    }

    // Add each flattened key/value parameter to the output.
    const auto flattenedParams = flattenQueryStringParams(params);
    for (const auto& [key, value] : flattenedParams) {
      auto item = folly::IOBuf::copyBuffer(
          "--" + kMultiTypeFormDataBoundary + "\r\n" +
          "Content-Disposition: form-data; name=\"" + key + "\"\r\n" + "\r\n" +
          value + "\r\n");
      if (buffer) {
        buffer->appendToChain(std::move(item));
      } else {
        buffer = std::move(item);
      }
    }
  }

  {
    // Handle adding files to the data.
    for (const auto& [name, resourceID] : files) {
      // Get info for the file.
      const auto fileInfo = fileInfoFn(resourceID);
      // Convert the data into necessary NSData.
      if (fileInfo.data.empty()) {
        if (error) {
          *error = "Unable to load file data for file \"" + name + "\".";
        }
        return nullptr;
      }

      const std::string fileExtension =
          fileInfo.fileName.substr(fileInfo.fileName.find_last_of(".") + 1);
      const std::string contentType =
          diamond::network::contentTypeForFileExtension(fileExtension);

      // Start the item with metadata
      auto item = folly::IOBuf::copyBuffer(
          "--" + kMultiTypeFormDataBoundary + "\r\n" +
          "Content-Disposition: form-data; name=\"" + name + "\"; " +
          "filename=\"" + fileInfo.fileName + "\"\r\n" +
          "Content-Type: " + contentType + "\r\n\r\n");

      // Add the file to the data.
      item->appendToChain(
          folly::IOBuf::wrapBuffer(fileInfo.data.data(), fileInfo.data.size()));

      // End the item
      item->appendToChain(folly::IOBuf::copyBuffer("\r\n"));

      if (buffer) {
        buffer->appendToChain(std::move(item));
      } else {
        buffer = std::move(item);
      }
    }
  }

  if (buffer) {
    // Signify the end of data, if we wrote anything.
    auto endingBuffer =
        folly::IOBuf::copyBuffer("--" + kMultiTypeFormDataBoundary + "--");
    buffer->appendToChain(std::move(endingBuffer));
  }

  return buffer;
}


ID NetworkRequestManager::makeRequest(
    const diamond::network::HTTPRequestMethod method,
    const diamond::network::HTTPRequestContentType contentType,
    const std::string& url,
    const Unstructured& getParamsRaw,
    const Unstructured& bodyParams,
    const diamond::network::NetworkRequestFiles& files,
    const diamond::network::NetworkRequestFileInfoFn& fileInfoFn,
    const diamond::network::NetworkRequestFileExistsFn& fileExistsFn,
    const std::string& urlCacheDirectoryPath,
    const Unstructured& requestHeaders,
    const bool disableTimeout,
    const NetworkRequestCallback& callback,
    const bool ExpectGraphQLStreamResponse) {
  // Generate a unique identifier for this request in order to later reference
  // it.
  const ID requestID = DIdentifierCreate();

  // Cleanup the URL string before we use it anywhere in this function.
  auto requestURLString = string::trim(url);

  // Compute the inputs and see if we have a cached response before processing.
  NetworkRequestInputs inputs = {
      .method = method,
      .contentType = contentType,
      .url = requestURLString,
      .getParams = getParamsRaw,
      .bodyParams = bodyParams,
      .files = files,
      .headers = requestHeaders,
      .ExpectGraphQLStreamResponse = ExpectGraphQLStreamResponse,
  };
  if (auto cachedResponse =
          folly::get_optional<std::optional>(cachedResponses_, inputs);
      cachedResponse.has_value()) {
    if (!cachedResponse->isValid()) {
      // No longer valid, so remove from cache and do not use.
      cachedResponses_.erase(inputs);
    } else {
      // We have a valid result in the cache, so just return it!
      callback(
          IDInvalid, // No pending request
          0, // No data, since it will reuse resource
          0, // No data, since it will reuse resource
          std::nullopt, // No error
          cachedResponse->headers, // Always needs headers
          cachedResponse->cachedResourceID,
          true // Responses from cache are always EOM
      );
      return IDInvalid;
    }
  }

  // Setup request
  if (requestURLString.empty()) {
    std::string error = "Must provide URL for request.";
    callback(
        IDInvalid,
        nullptr,
        0,
        Unstructured(std::move(error)),
        std::nullopt,
        std::nullopt,
        true);
    return IDInvalid;
  }

  auto getParams = getParamsRaw;
  NetworkRequestParamAdjustments adjustments;


  const bool isFacebookGraphRequest =
      diamond::network::isFacebookGraphURLString(requestURLString);

  // Check if rate limiter applies and if it does whether to block request.
  if (isFacebookGraphRequest && !facebookGraphRateLimiter_.allowCall()) {
    std::string error = "Request rate limit exceeded.";
    callback(
        IDInvalid,
        nullptr,
        0,
        Unstructured(std::move(error)),
        std::nullopt,
        std::nullopt,
        true);
    return IDInvalid;
  }

  getParams = diamond::network::adjustNetworkRequestParams(
      std::move(getParams), adjustments);
  // Add get parameters to query string
  if (auto queryString = diamond::network::asQueryString(getParams);
      !queryString.empty()) {
    requestURLString +=
        (requestURLString.find("?") == std::string::npos ? "?" : "&") +
        queryString;
  }

  auto requestURL = diamond::url::fromString(requestURLString);
  if (!requestURL.has_value()) {
    std::string error = "Must provide URL for request.";
    callback(
        IDInvalid,
        nullptr,
        0,
        Unstructured(std::move(error)),
        std::nullopt,
        std::nullopt,
        true);
    return IDInvalid;
  }

  if (!requestURL->schemeIsHttpLike()) {
    std::string error = "Unsupported scheme for URL: " + requestURL->string();
    callback(
        IDInvalid,
        nullptr,
        0,
        Unstructured(std::move(error)),
        std::nullopt,
        std::nullopt,
        true);
    return IDInvalid;
  }

  auto request = diamond::network::HttpRequest(
      HTTPMethodName(method), requestURL->string());

  // If disabled timeout is requested, we do not want to actually remove the
  // timeout completely, so we just give a much longer timeout than the default,
  // which effectively disables it.
  if (disableTimeout) {
    // We just want this to be long, so we set all the timeouts to be the same
    // long number.
    const std::chrono::milliseconds timeout = std::chrono::minutes(10);
    request.setConnectionTimeout(timeout);
    request.setIdleTimeout(timeout);
    request.setRequestTimeout(timeout);
  }

  // Use https://developer.mozilla.org/en-US/docs/Web/HTTP/Methods to confirm
  // which methods can have a body.
  std::unique_ptr<diamond::network::HttpBodyProvider> bodyProvider =
      nullptr;
  switch (method) {
    case diamond::network::HTTPRequestMethod::POST:
    case diamond::network::HTTPRequestMethod::PUT:
    case diamond::network::HTTPRequestMethod::PATCH: {
      // These methods DO include a body.
      if (contentType ==
              diamond::network::HTTPRequestContentType::APPLICATION_JSON &&
          !files.empty()) {
        std::string error =
            "Network request included files but specified application/json content type.";
        callback(
            IDInvalid,
            nullptr,
            0,
            Unstructured(std::move(error)),
            std::nullopt,
            std::nullopt,
            true);
        return IDInvalid;
      }

      if (contentType ==
              diamond::network::HTTPRequestContentType::MULTIPART_FORM_DATA ||
          (!files.empty() &&
           contentType == diamond::network::HTTPRequestContentType::AUTO)) {
        // We upload as multipart/form-data if specified as such or we have
        // files and default specified.
        std::string error;
        auto body =
            _multipartFormDataBody(bodyParams, files, fileInfoFn, &error);
        if (!error.empty() || body == nullptr) {
          callback(
              IDInvalid,
              nullptr,
              0,
              Unstructured(std::move(error)),
              std::nullopt,
              std::nullopt,
              true);
          return IDInvalid;
        }

        request.setHeader(
            kHeaderContentType,
            "multipart/form-data; boundary=" + kMultiTypeFormDataBoundary);
        request.setHeader(
            kHeaderContentLength,
            std::to_string(body->computeChainDataLength()));
        bodyProvider = diamond::network::HttpBodyProvider::fromIOBuf(body);
      } else {
        // We upload as application/json if specified or auto and no files.
        auto body = bodyParams.asStringWithDoubleEscape();
        request.setHeader(kHeaderContentType, kContentTypeApplicationJSON);
        request.setHeader(kHeaderContentLength, std::to_string(body.length()));
        bodyProvider =
            diamond::network::HttpBodyProvider::fromString(std::move(body));
      }
      break;
    }

    case diamond::network::HTTPRequestMethod::DELETE:
    case diamond::network::HTTPRequestMethod::GET:
    case diamond::network::HTTPRequestMethod::HEAD:
    case diamond::network::HTTPRequestMethod::OPTIONS:
      // These methods do NOT include a body.
      bodyProvider = diamond::network::HttpBodyProvider::fromString("");
      break;
  }

  // Add headers
  const auto& requestHeadersMap = requestHeaders.asMap();
  if (requestHeadersMap != Unstructured::emptyMap()) {
    for (const auto& [key, value] : requestHeadersMap) {
      request.setHeader(key, value.asString());
    }
  }


  // Setup callbacks
  auto callbacks = std::make_unique<NetworkCallbackManager>(
      requestID, weak_from_this(), inputs.ExpectGraphQLStreamResponse);

  const auto& s = service(NetworkRequestServiceType::Normal);
  if (s == nullptr) {
    callback(
        IDInvalid,
        nullptr,
        0,
        Unstructured(std::string("No network service is available.")),
        std::nullopt,
        std::nullopt,
        true);
    return IDInvalid;
  }

  auto token = s->sendRequest(
      request,
      std::move(bodyProvider),
      std::move(callbacks),
      s->executor());

  requests_[requestID] = {
      .inputs = std::move(inputs),
      .requestToken = std::move(token),
      .callback = callback,
  };

  return requestID;
}

void NetworkRequestManager::successHandler(
    const ID requestID,
    diamond::network::HttpResponse&& response,
    std::unique_ptr<folly::IOBuf> ioBuf,
    bool isEOM) {
  // If the http code is not a 200 code, then consider it an error, but still
  // process the response as there may be a response we can process.
  std::optional<Unstructured> error = std::nullopt;
  if (const auto code = response.code(); code < 200 || code >= 300) {
    error = Unstructured(
        NetworkRequestService::errorDescriptionForHTTPStatusCode(code));
  }

  auto buffer = ioBuf->coalesce(); // Have to get all the data into one range.

  auto* const request = folly::get_ptr(requests_, requestID);
  if (request && request->callback) {
    request->callback(
        requestID,
        buffer.data(),
        buffer.size(),
        std::move(error),
        _unstructuredResponseHeaders(response.headers()),
        std::nullopt,
        isEOM);
  }

  // Don't try to set caching nor clean the request until we get the end of
  // message.
  if (!isEOM) {
    return;
  }

  // If the callback set a cached response, then we need to parse the headers
  // and see if we should keep it.

  if (request) {
    if (auto* const cachedResponse =
            folly::get_ptr(cachedResponses_, request->inputs);
        cachedResponse &&
        cachedResponse->cachedResourceID != diamond::engine::IDInvalid) {
      auto headers = _unstructuredResponseHeaders(response.headers());
      const auto timeout = cacheTimeFromResponseHeaders(headers);
      if (timeout.has_value()) {
        cachedResponse->setTimeout(*timeout);
        cachedResponse->headers = std::move(headers);
      } else {
        // We should not cache the response to this request.
        cachedResponses_.erase(request->inputs);
      }
    }
  }

  cleanupRequest(requestID);
}

void NetworkRequestManager::failureHandler(
    const ID requestID,
    const diamond::network::HttpError& error) {
  DEReportWarning(
      "Network request failed with error: %s", error.description().c_str());
  auto* const request = folly::get_ptr(requests_, requestID);
  if (request && request->callback) {
    request->callback(
        requestID,
        nullptr, // No data
        0, // No length
        Unstructured(NetworkRequestService::errorDescription(error)),
        std::nullopt, // No headers
        std::nullopt,
        true);
  }

  cleanupRequest(requestID);
}

void NetworkRequestManager::cleanupRequest(const ID requestID) {
  requests_.erase(requestID);
}

bool NetworkRequestManager::cancelRequest(const ID requestID) {
  // TODO: This may result in a failure coming back, so we may need to handle
  // that.

  if (auto* const requestInfo = folly::get_ptr(requests_, requestID)) {
    requestInfo->requestToken->cancel();
    cleanupRequest(requestID);
    return true;
  }
  return false;
}

void NetworkRequestManager::setCachedResponseForRequest(
    const ID requestID,
    const ID cacheResponseForResourceID,
    const std::string& urlCacheDirectoryPath) {
  auto* const request = folly::get_ptr(requests_, requestID);
  if (!request) {
    DEReportMustFix(
        "Attempted to set cached response for request, but request not found.");
    return;
  }

  // Get or create the cached response for the request inputs.
  auto& cachedResponse = cachedResponses_[request->inputs];
  // Set the identifier for it.
  cachedResponse.cachedResourceID = cacheResponseForResourceID;
}

void NetworkRequestManager::reset(void) {
  requests_.clear();

  // NOTE: We do not clear cachedResponses_ as we want those to persist for the
  // lifetime of the document and not reset when the prototype restarts.
}

const std::shared_ptr<NetworkRequestService>& NetworkRequestManager::service(
    const NetworkRequestServiceType serviceType) const {

  if (service_ == nullptr) {
    service_ = NetworkRequestServiceProvider::getSharedNetworkRequestService(
        NetworkRequestServiceType::Normal, engineConfig_);
  }
  return service_;
}
} // namespace diamond::network
