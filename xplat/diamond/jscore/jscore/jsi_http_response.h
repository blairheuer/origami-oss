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

#include <optional>
#include <string>
#include <vector>

#include <diamond/foundation/unstructured.h>
#include <diamond/jscore/JSIFunctionalClass.h>
#include <hermes/hermes.h>

namespace diamond::js {

/// Host object representing an HTTP response. Stores raw response bytes
/// and headers, with lazy parsing methods: text(), json(), arrayBuffer().
///
/// Properties:
///   ok      — bool, true if no error occurred
///   headers — JS object with response header key-value pairs
///
/// Methods:
///   text()        — returns body as UTF-8 string
///   json()        — returns body parsed as JSON
///   arrayBuffer() — returns body as ArrayBuffer
class HttpResponse final : public JSIFunctionalClass {
 public:
  HttpResponse(
      std::vector<uint8_t> data,
      std::optional<diamond::engine::Unstructured> headers,
      bool ok);

 private:
  std::unordered_map<std::string, js::getterFn> initGetters();

  facebook::jsi::Value getOk(facebook::jsi::Runtime& rt);
  facebook::jsi::Value getHeaders(facebook::jsi::Runtime& rt);
  facebook::jsi::Value getText(facebook::jsi::Runtime& rt);
  facebook::jsi::Value getJson(facebook::jsi::Runtime& rt);
  facebook::jsi::Value getArrayBuffer(facebook::jsi::Runtime& rt);

  /// Raw response body bytes.
  std::vector<uint8_t> data_;
  /// Response headers.
  std::optional<diamond::engine::Unstructured> headers_;
  /// Whether the response was successful (no error).
  bool ok_;
};

} // namespace diamond::js
