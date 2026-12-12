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

#include "jsi_resource.h"

using namespace facebook::jsi;

namespace diamond::js {

JSIResource::JSIResource(engine::ID resourceId, std::string type)
    : JSIFunctionalClass("Resource", initGetters(), {}),
      resourceId_(resourceId),
      type_(std::move(type)) {}

JSIResource::JSIResource(
    engine::ID resourceId,
    std::string type,
    std::shared_ptr<const engine::Resource> resource)
    : JSIFunctionalClass("Resource", initGetters(), {}),
      resourceId_(resourceId),
      type_(std::move(type)),
      resource_(std::move(resource)) {}

std::unordered_map<std::string, js::getterFn> JSIResource::initGetters() {
  return {
      {"id", [this](auto&& rt) { return getId(rt); }},
      {"type", [this](auto&& rt) { return getType(rt); }},
  };
}

Value JSIResource::getId(Runtime& /* rt */) {
  return Value(static_cast<double>(resourceId_));
}

Value JSIResource::getType(Runtime& rt) {
  return String::createFromUtf8(rt, type_);
}

} // namespace diamond::js
