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

#include <chrono>
#include <map>
#include <string>
#include <vector>

#include <EngineConfig/INetworkRequestManagerEngineConfig.h>
#include <diamond/core/url.h>
#include <diamond/foundation/types.h>
#include <diamond/foundation/unstructured.h>
#include <diamond/network/generated/HTTPRequestContentType_generated.h>
#include <diamond/network/generated/HTTPRequestMethod_generated.h>
#include <folly/container/F14Map.h>
#include <folly/container/F14Set.h>

namespace diamond::engine {
class Resource;
} // namespace diamond::engine

namespace diamond::network {
#pragma mark - Defines

/// Struct of file info for a network request.
struct NetworkRequestFileInfo {
  std::string fileName;
  const std::vector<uint8_t>& data;
};

/// Function to get file info for a network request.
using NetworkRequestFileInfoFn =
    std::function<NetworkRequestFileInfo(const engine::ID resourceID)>;

/// Function to check whether a file exists locally to send for network request.
using NetworkRequestFileExistsFn =
    std::function<bool(const engine::ID resourceID)>;

// Map of files to upload with network requests.
using NetworkRequestFiles = folly::F14FastMap<std::string, engine::ID>;

#pragma mark - Constants

extern const std::string kHeaderContentType;
extern const std::string kHeaderContentLength;

extern const std::string kContentTypeApplicationJSON;
extern const std::string kContentTypeMultipartFormData;


#pragma mark - Helpers

/// Helper to get request data as a std::string.
std::optional<std::string> stringFromRequestData(
    const unsigned char* responseDataBytes,
    const size_t responseDataLength);
#pragma mark - Params

/// Returns the parameters as a query string; e.g. ?foo=bar.
std::string asQueryString(const diamond::engine::Unstructured& params);

/// Returns a map of query string keys and values flattened from the
/// Unstructured object. This will turn arrays into foo[]=1, foo[]=2 and maps
/// into foo[bar]=1, foo[baz]=2 and do so recursively for use in get query
/// strings and body post params. Stored in std::map to maintain an order of the
/// query params, so the resulting order is always understood; this will order
/// alphabetically increasing.
std::map<std::string, std::string> flattenQueryStringParams(
    const diamond::engine::Unstructured& params);

#pragma mark - HTTP Request Methods

/// Returns a vector of the HTTPRequestMethods.
std::vector<std::string> HTTPRequestMethodNames(void);

/// Returns the name for the given HTTPRequestMethod.
std::string HTTPMethodName(const HTTPRequestMethod method);

#pragma mark - Content Types

/// Returns a vector of the HTTPRequestContentTypes to display.
std::vector<std::string> HTTPRequestContentTypeNames(void);

/// Returns the content type based on the file extension.
std::string contentTypeForFileExtension(const std::string& fileExtension);

/// Returns the file extension based on the content type.
std::string fileExtensionForContentType(const std::string& contentType);

#pragma mark - Graph

/// Returns whether the url string is for facebook graph (e.g.
/// graph.facebook.com).
bool isFacebookGraphURLString(const std::string& urlString);

/// Defines adjustments to make to request params in function below.
struct NetworkRequestParamAdjustments {
  /// Adds the key/value to the params. Does not overwrite if key already exists
  /// by default.
  NetworkRequestParamAdjustments& addParam(
      const std::string& key,
      const std::string& value,
      const bool overwrite = false);

  /// Removes the key from the params.
  NetworkRequestParamAdjustments& removeParam(const std::string& key);

  friend diamond::engine::Unstructured adjustNetworkRequestParams(
      diamond::engine::Unstructured params,
      const NetworkRequestParamAdjustments& adjustments);

 private:
  /// Stores the key/value pairs to add to params.
  folly::F14FastMap<std::string, std::string> paramsToAdd_;
  /// Stores the keys for params to add that should overwrite if already set and
  /// not empty.
  folly::F14FastSet<std::string> paramsToOverwrite_;
  /// Stores the keys to remove from params.
  folly::F14FastSet<std::string> paramsToRemove_;
};

/// Adjusts request parameters based on
/// NetworkRequestParamAdjustments.
diamond::engine::Unstructured adjustNetworkRequestParams(
    diamond::engine::Unstructured params,
    const NetworkRequestParamAdjustments& adjustments);

/// Takes any query parameters on the url string and adds them to the
/// params, returning an updated params. This will not modify the
/// urlString, so you should separately remove them if necessary.
diamond::engine::Unstructured addNetworkRequestParamsFromURLString(
    diamond::engine::Unstructured params,
    const std::string& urlString);

#pragma mark - Cache-Control

/// Returns the amount of time that the response can be cached based on headers.
std::optional<std::chrono::seconds> cacheTimeFromResponseHeaders(
    const std::optional<diamond::engine::Unstructured>& headers);
} // namespace diamond::network
