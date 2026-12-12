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

#include "NetworkUtils.h"

#include <iostream>
#include <map>
#include <mutex>
#include <string>
#include <vector>

#include <EngineConfig/INetworkRequestManagerEngineConfig.h>
#include <PreferencesEngine/Preferences.h>
#include <diamond/core/url.h>
#include <diamond/foundation/unstructured.h>
#include <diamond/unicode/text_utils.h>
#include <diamond/unicode/u8_utils.h>
#include <diamond/utils/string.h>
#include <folly/String.h>

namespace diamond::network {
#pragma mark - Constants

const std::string kHeaderContentType = "Content-Type";
const std::string kHeaderContentLength = "Content-Length";

const std::string kContentTypeApplicationJSON = "application/json";
const std::string kContentTypeMultipartFormData = "multipart/form-data";


#pragma mark - Helpers

std::optional<std::string> stringFromRequestData(
    const unsigned char* responseDataBytes,
    const size_t responseDataLength) {
  if (!diamond::unicode::isUTF8(
          reinterpret_cast<const char* const>(responseDataBytes),
          responseDataLength)) {
    return std::nullopt;
  }
  return std::string(responseDataBytes, responseDataBytes + responseDataLength);
}

#pragma mark - Params

inline static std::string _trim(const std::string& value) {
  return diamond::string::trim(value);
}

inline static std::string _escape(const std::string& value) {
  // Note: Use folly::UriEscapeMode::ALL instead of folly::UriEscapeMode::QUERY
  // so that spaces are encoded as %20 instead of +.
  return folly::uriEscape<std::string>(value, folly::UriEscapeMode::ALL);
}

static void process(
    const diamond::engine::Unstructured& params,
    const std::string& key,
    std::map<std::string, std::string>& result,
    const bool recursiveMaps,
    const bool root) {
  if (params.type() == diamond::engine::UnstructuredType::MAP
      // Only process as a map if we want recursive maps or this is the root
      // map. Otherwise, the map will be turned into JSON in the else below.
      && (recursiveMaps || root)) {
    const auto& map = params.asMap();
    for (const auto& [itemKey, itemValue] : map) {
      process(
          itemValue,
          key + (root ? "" : "[") + _trim(itemKey) + (root ? "" : "]"),
          result,
          recursiveMaps,
          false);
    }
  } else if (params.type() == diamond::engine::UnstructuredType::ARRAY) {
    const auto& array = params.asArray();
    if (root) {
      for (const auto& item : array) {
        process(
            item,
            "",
            result,
            recursiveMaps,
            true // Arrays allow recursively nesting and still being the root.
        );
      }
    } else {
      for (size_t idx = 0; idx < array.size(); ++idx) {
        process(
            array.at(idx),
            key + "[" + std::to_string(idx) + "]",
            result,
            recursiveMaps,
            false);
      }
    }
  } else if (!key.empty()) {
    auto value = _trim(params.asString());
    if (!value.empty()) {
      result[key] = std::move(value);
    }
  }
}

std::string asQueryString(const diamond::engine::Unstructured& params) {
  std::map<std::string, std::string> flattened;
  process(params, "", flattened, false, true);
  if (flattened.empty()) {
    return "";
  }

  std::ostringstream outstream;
  bool first = true;
  for (const auto& [key, value] : flattened) {
    if (first) {
      first = false;
    } else {
      outstream << "&";
    }
    outstream << _escape(key) << "=" << _escape(value);
  }
  return outstream.str();
}

std::map<std::string, std::string> flattenQueryStringParams(
    const diamond::engine::Unstructured& params) {
  std::map<std::string, std::string> result;
  process(params, "", result, true, true);
  return result;
}

#pragma mark - HTTP Request Methods

std::vector<std::string> HTTPRequestMethodNames(void) {
  static std::once_flag t;
  static std::vector<std::string> names;
  std::call_once(t, [&]() {
    const auto& methods = EnumValuesHTTPRequestMethod();
    for (const auto method : methods) {
      names.emplace_back(EnumNameHTTPRequestMethod(method));
    }
  });
  return names;
}

std::string HTTPMethodName(const HTTPRequestMethod method) {
  return std::string(EnumNameHTTPRequestMethod(method));
}

#pragma mark - Content Types

std::vector<std::string> HTTPRequestContentTypeNames(void) {
  // Should match items in diamond::network::HTTPRequestContentType
  return {
      "Auto",
      "application/json",
      "multipart/form-data",
  };
}

// NOTE: You can have multiple entries with the same file extension or content
// type for lookups. The first one to match will be returned, so order based on
// lookup preference.
static const struct {
  std::string fileExtension;
  std::string contentType;
} FileExtensionContentTypeLUT[] = {
    // Common file types
    {"aiff", "audio/aiff"},
    {"aif", "audio/aiff"},
    {"dae", "model/vnd.collada+xml"},
    {"usdz", "model/vnd.usdz+zip"},
    {"gif", "image/gif"},
    {"webp", "image/webp"},
    {"hdr", "image/vnd.radiance"},
    {"exr", "image/exr"},
    {"jpeg", "image/jpeg"},
    {"jpg", "image/jpeg"},
    {"js", "text/javascript"},
    {"json", "application/json"},
    {"m4a", "audio/x-m4a"},
    {"m4v", "video/x-m4v"},
    {"mov", "video/quicktime"},
    {"mp3", "audio/mpeg"},
    {"mp3", "audio/mpeg3"},
    {"mp4", "video/mp4"},
    {"mp4", "audio/mp4"},
    {"mpg", "video/mpeg"},
    {"png", "image/png"},
    {"tiff", "image/tiff"},
    {"tif", "image/tiff"},
    {"txt", "text/plain"},
    {"wav", "audio/vnd.wave"},
    {"wav", "audio/x-wav"},

    // Custom file types
    {"kf", "image/x.fb.keyframes"},
    {"lottie", "application/zip+lottie"},
};

std::string contentTypeForFileExtension(const std::string& fileExtension) {
  for (const auto& item : FileExtensionContentTypeLUT) {
    if (item.fileExtension == fileExtension) {
      return item.contentType;
    }
  }

  // Unknown, so just return a generic default content type.
  return "application/octet-stream";
}

std::string fileExtensionForContentType(const std::string& contentType) {
  for (const auto& item : FileExtensionContentTypeLUT) {
    if (item.contentType == contentType) {
      return item.fileExtension;
    }
  }

  // Unknown, so just return an empty file extension.
  return "";
}

#pragma mark - Graph
bool isFacebookGraphURLString(const std::string& urlString) {
  const auto url = diamond::url::fromString(urlString);
  if (!url.has_value()) {
    return false;
  }
  return diamond::string::starts_with(url->host(), "graph.") &&
      diamond::string::ends_with(url->host(), ".facebook.com");
}

NetworkRequestParamAdjustments& NetworkRequestParamAdjustments::addParam(
    const std::string& key,
    const std::string& value,
    const bool overwrite) {
  paramsToAdd_[key] = value;
  paramsToRemove_.erase(key); // Clear if separately told to remove.
  if (overwrite) {
    paramsToOverwrite_.emplace(key);
  }
  return *this;
}

NetworkRequestParamAdjustments& NetworkRequestParamAdjustments::removeParam(
    const std::string& key) {
  paramsToRemove_.emplace(key);
  paramsToAdd_.erase(key); // Clear if separately told to add
  return *this;
}

inline static bool mapValueIsNonEmptyString(
    const engine::Unstructured::Map& map,
    const std::string& key) {
  if (map.contains(key)) {
    const auto& value = map.at(key);
    if (value.type() == engine::UnstructuredType::STRING &&
        !value.asString().empty()) {
      return true;
    }
  }
  return false;
}

diamond::engine::Unstructured adjustNetworkRequestParams(
    diamond::engine::Unstructured params,
    const NetworkRequestParamAdjustments& adjustments) {
  using diamond::engine::Unstructured;

  // Bail early if no adjustments to make.
  if (adjustments.paramsToAdd_.empty() && adjustments.paramsToRemove_.empty()) {
    return params;
  }

  // Handle params based on whether it is a map or array.
  if (params.type() == engine::UnstructuredType::MAP ||
      params.type() == engine::UnstructuredType::UNDEFINED) {
    Unstructured::Map result = params.asMap();
    // Remove
    for (const auto& removeKey : adjustments.paramsToRemove_) {
      result.erase(removeKey);
    }
    // Add (if not already set to something non-empty)
    for (const auto& [addKey, addValue] : adjustments.paramsToAdd_) {
      if (adjustments.paramsToOverwrite_.contains(addKey) ||
          !mapValueIsNonEmptyString(result, addKey)) {
        result[addKey] = addValue;
      }
    }
    return result;
  } else if (params.type() == engine::UnstructuredType::ARRAY) {
    Unstructured::Array array = params.asArray();
    // Track the keys to add that we will skip adding because either we
    // overwrote them in place or found them and are not supposed to overwrite
    // them.
    folly::F14FastSet<std::string> addKeysToSkip;
    // Remove and overwrite adds that require overwriting.
    {
      Unstructured::Array result;
      result.reserve(array.size());
      for (const auto& item : array) {
        if (item.type() == engine::UnstructuredType::MAP) {
          // If a map, then remove all keys to remove.
          engine::Unstructured::Map map = item.asMap();
          for (const auto& removeKey : adjustments.paramsToRemove_) {
            map.erase(removeKey);
          }
          // Check for params we will be trying to add and overwrite if found
          // and desired. Note that we could overwrite it multiple times if it
          // exists multiple times, but that is good as then it will go through
          // as expected.
          for (const auto& [addKey, addValue] : adjustments.paramsToAdd_) {
            if (map.contains(addKey)) {
              if (adjustments.paramsToOverwrite_.contains(addKey) ||
                  !mapValueIsNonEmptyString(map, addKey)) {
                map[addKey] = addValue;
              }
              addKeysToSkip.insert(addKey);
            }
          }
          if (!map.empty()) {
            // Add the non-empty map to keep it.
            result.emplace_back(map);
          }
        } else {
          // If not a map, then just keep as is.
          result.emplace_back(item);
        }
      }
      array = std::move(result);
    }
    // Add (if not already set to something non-empty)
    for (const auto& [addKey, addValue] : adjustments.paramsToAdd_) {
      if (!addKeysToSkip.contains(addKey)) {
        array.emplace_back(Unstructured::Map{{addKey, addValue}});
      }
    }
    return array;
  } else {
    return params;
  }
}

inline static void _addQueryParamsToUnstructuredMap(
    const std::vector<std::pair<std::string, std::string>>& queryParams,
    diamond::engine::Unstructured::Map& map) {
  for (const auto& queryParam : queryParams) {
    map[queryParam.first] = queryParam.second;
  }
}

diamond::engine::Unstructured addNetworkRequestParamsFromURLString(
    diamond::engine::Unstructured params,
    const std::string& urlString) {
  using diamond::engine::Unstructured;

  // Parse the url string, return params as is if unable to parse.
  auto url = diamond::url::fromString(urlString);
  if (!url.has_value()) {
    return params;
  }

  // Grab the query params and return if there are none.
  const auto& queryParams = url->getQueryParams();
  if (queryParams.empty()) {
    return params;
  }

  // Add the query params based on how the params are setup.
  if (params.type() == engine::UnstructuredType::MAP) {
    // Map, so just add to the map directly.
    auto result = params.asMap();
    _addQueryParamsToUnstructuredMap(queryParams, result);
    return result;
  } else if (params.type() == engine::UnstructuredType::ARRAY) {
    // Array, so add as a map at end of array.
    Unstructured::Array result = params.asArray();

    Unstructured::Map map;
    _addQueryParamsToUnstructuredMap(queryParams, map);
    result.emplace_back(std::move(map));

    return result;
  } else {
    // Turn the params into a map to contain the get params. If the params
    // were not a map or an array, they were going to be ignored anyways.
    Unstructured::Map result;
    _addQueryParamsToUnstructuredMap(queryParams, result);
    return result;
  }
}

#pragma mark - Cache-Control

std::optional<std::chrono::seconds> cacheTimeFromResponseHeaders(
    const std::optional<diamond::engine::Unstructured>& headers) {
  // No headers, then we have no indication that we can cache it.
  if (!headers.has_value()) {
    return std::nullopt;
  }

  // Find the Cache-Control and Age headers, if they exist, using
  // case-insensitive search and store the values that we find.
  std::string cacheControl = "";
  std::chrono::seconds age = std::chrono::seconds::zero();
  const auto& headersMap = headers->asMap();
  for (auto& [key, value] : headersMap) {
    const std::string lowercaseKey = diamond::unicode::lowercase(key);
    if (lowercaseKey == "cache-control") {
      cacheControl = value.asString();
    } else if (lowercaseKey == "age") {
      age = std::chrono::seconds(value.asInteger());
    }
  }

  // If nothing found for Cache-Control header, then we have no indication that
  // we can cache it.
  if (cacheControl.empty()) {
    return std::nullopt;
  }

  // Read the directives and see if we can cache it.
  bool publicCacheable = false;
  std::optional<std::chrono::seconds> publicMaxAge = std::nullopt;
  bool privateCacheable = false;
  std::optional<std::chrono::seconds> privateMaxAge = std::nullopt;
  const auto directives =
      string::split_with_token(string::trim(cacheControl), ",");
  for (auto& directive : directives) {
    const auto directiveParts =
        string::split_with_token(string::trim(directive), "=");
    if (directiveParts.empty()) {
      continue;
    }
    const auto lowercaseDirective =
        diamond::unicode::lowercase(directiveParts.at(0));
    if (lowercaseDirective == "public") {
      // Can be stored in a public cache, which also allows a private cache
      // which we are.
      publicCacheable = true;
    } else if (lowercaseDirective == "private") {
      // Can be stored in a private cache, which we are.
      privateCacheable = true;
    } else if (lowercaseDirective == "s-maxage") {
      // Private max age specified, so try to read value.
      if (directiveParts.size() > 1) {
        privateMaxAge = std::chrono::seconds(std::stoi(directiveParts.at(1)));
      }
    } else if (lowercaseDirective == "max-age") {
      // Public max age specified, so try to read value.
      if (directiveParts.size() > 1) {
        publicMaxAge = std::chrono::seconds(std::stoi(directiveParts.at(1)));
      }
    } else if (lowercaseDirective == "no-cache") {
      // Can be cached, but must be revalidated, so we will refetch everytime.
      // Immediately return not cacheable.
      return std::nullopt;
    } else if (lowercaseDirective == "no-store") {
      // Cannot store in any cache.
      // Immediately return not cacheable.
      return std::nullopt;
    } else if (lowercaseDirective == "must-understand") {
      // Must be able to understand caching based on response status code. Too
      // much work. Immediately return not cacheable.
      return std::nullopt;
    }
  }

  // If public cacheable or private cacheable, then return the cache time. Not
  // that this can be zero if allowed to cache indefinitely. We also subtract
  // the age, if not caching indefinitely and we have an age provided.
  if (privateCacheable && privateMaxAge.has_value()) {
    return *privateMaxAge > age ? *privateMaxAge - age : age;
  } else if (
      (publicCacheable || privateCacheable) && publicMaxAge.has_value()) {
    return *publicMaxAge > age ? *publicMaxAge - age : age;
  }

  // We could not determine that this could be cached, so do not cache.
  return std::nullopt;
}
} // namespace diamond::network
