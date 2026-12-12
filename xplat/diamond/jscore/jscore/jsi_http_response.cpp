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

#include "jsi_http_response.h"

#include <cstring>

#include <diamond/foundation/unstructured_parser.h>
#include "jsi_engine_interop.h"

using namespace facebook::jsi;

namespace diamond::js {

HttpResponse::HttpResponse(
    std::vector<uint8_t> data,
    std::optional<diamond::engine::Unstructured> headers,
    bool ok)
    : JSIFunctionalClass("HttpResponse", initGetters(), {}),
      data_(std::move(data)),
      headers_(std::move(headers)),
      ok_(ok) {}

std::unordered_map<std::string, js::getterFn> HttpResponse::initGetters() {
  return {
      {"ok", [this](auto&& rt) { return getOk(rt); }},
      {"headers", [this](auto&& rt) { return getHeaders(rt); }},
      {"text", [this](auto&& rt) { return getText(rt); }},
      {"json", [this](auto&& rt) { return getJson(rt); }},
      {"arrayBuffer", [this](auto&& rt) { return getArrayBuffer(rt); }},
  };
}

Value HttpResponse::getOk(Runtime& /*rt*/) {
  return Value(ok_);
}

Value HttpResponse::getHeaders(Runtime& rt) {
  if (!headers_.has_value()) {
    return Value::undefined();
  }

  // Convert Unstructured headers to JSI Value using the same path
  // as the port system (engineValueToJSIValue with Type::UNSTRUCTURED).
  std::string error;
  return engineValueToJSIValue(
      diamond::engine::Value(*headers_),
      diamond::engine::Type::UNSTRUCTURED,
      rt,
      nullptr,
      error);
}

Value HttpResponse::getText(Runtime& rt) {
  // Return a function that returns the body as a string
  auto data = &data_;
  return Function::createFromHostFunction(
      rt,
      PropNameID::forAscii(rt, "text"),
      0,
      [data](Runtime& rt, const Value&, const Value*, size_t) -> Value {
        std::string body(data->begin(), data->end());
        return String::createFromUtf8(rt, body);
      });
}

Value HttpResponse::getJson(Runtime& rt) {
  // Return a function that parses the body as JSON using the same path
  // as NetworkRequestSharedAsyncPromise: parseJSONToUnstructured → Value.
  // The conversion to JSI uses engineValueToJSIValue (same as port system).
  auto data = &data_;
  return Function::createFromHostFunction(
      rt,
      PropNameID::forAscii(rt, "json"),
      0,
      [data](Runtime& rt, const Value&, const Value*, size_t) -> Value {
        std::string body(data->begin(), data->end());
        auto parsed = diamond::engine::parseJSONToUnstructured(body);
        if (!parsed.has_value()) {
          return Value::undefined();
        }

        // Convert Unstructured → JSI Value using the same conversion
        // path that the port system uses for Type::UNSTRUCTURED.
        // This keeps behavior identical to NetworkRequestPatch.
        std::string error;
        return engineValueToJSIValue(
            diamond::engine::Value(*parsed),
            diamond::engine::Type::UNSTRUCTURED,
            rt,
            nullptr,
            error);
      });
}

Value HttpResponse::getArrayBuffer(Runtime& rt) {
  // Return a function that returns the body as an ArrayBuffer
  auto data = &data_;
  return Function::createFromHostFunction(
      rt,
      PropNameID::forAscii(rt, "arrayBuffer"),
      0,
      [data](Runtime& rt, const Value&, const Value*, size_t) -> Value {
        auto buffer =
            rt.global()
                .getPropertyAsFunction(rt, "ArrayBuffer")
                .callAsConstructor(rt, static_cast<int>(data->size()));
        auto arrayBuffer = buffer.getObject(rt).getArrayBuffer(rt);
        if (!data->empty() && arrayBuffer.size(rt) >= data->size()) {
          std::memcpy(arrayBuffer.data(rt), data->data(), data->size());
        }
        return Value(rt, buffer);
      });
}

} // namespace diamond::js
