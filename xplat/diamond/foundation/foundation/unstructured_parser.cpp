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

#include "unstructured_parser.h"

#include <diamond/DEReport/DEReport.h>
#include <diamond/foundation/unstructured.h>
#include <folly/dynamic.h>
#include <folly/json.h>

namespace diamond::engine {
/// Unstructured is similar to folly::dynamic this method converts dynamic to
/// Unstructured.
static Unstructured unstructuredFromDynamic(const folly::dynamic& data) {
  if (data.isObject()) {
    Unstructured::Map umap;
    for (const auto& pair : data.items()) {
      umap[pair.first.asString()] = unstructuredFromDynamic(pair.second);
    }
    return umap;
  } else if (data.isArray()) {
    engine::Unstructured::Array uarr;
    uarr.reserve(data.size());
    for (const auto& val : data) {
      uarr.push_back(unstructuredFromDynamic(val));
    }
    return uarr;
  } else if (data.isDouble()) {
    return Unstructured(data.asDouble());
  } else if (data.isBool()) {
    return Unstructured(data.asBool());
  } else if (data.isInt()) {
    return Unstructured(data.asInt());
  } else if (data.isString()) {
    return Unstructured(data.asString());
  } else if (data.isNull()) {
    return engine::Unstructured::empty();
  } else {
    DEReportMustFix("Invalid dynamic type in unstructured data");
    return engine::Unstructured::empty();
  }
}

std::optional<Unstructured> parseJSONToUnstructured(
    const folly::StringPiece data) {
  using folly::dynamic;
  using folly::json::parse_error;

  try {
    folly::json::serialization_opts options;
    options.allow_nan_inf = true;
    options.double_fallback = true;
    options.encode_non_ascii = true;
    options.skip_invalid_utf8 = true;

    folly::dynamic parsed = folly::parseJson(data, options);
    return unstructuredFromDynamic(parsed);
  } catch (const parse_error&) {
  }

  return std::nullopt;
}
} // namespace diamond::engine
