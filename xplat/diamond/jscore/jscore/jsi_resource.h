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

#include <memory>
#include <string>

#include <diamond/foundation/Resource.h>
#include <diamond/foundation/types.h>
#include <diamond/jscore/JSIFunctionalClass.h>
#include <hermes/hermes.h>

namespace diamond::js {

/// Opaque host object for non-image resource types (video, sound, 3D model).
/// Created exclusively from C++ (e.g., by JSHttpManager when an HTTP response
/// produces a resource) and handed to JS as a read-only reference. JS code
/// cannot construct Resource instances directly — they are engine-managed
/// objects backed by real files/data.
///
/// Properties (read-only from JS):
///   id   — number, the engine resource identifier (engine-generated)
///   type — string, one of "image", "video", "sound", "3dmodel"
class JSIResource final : public JSIFunctionalClass {
 public:
  JSIResource(engine::ID resourceId, std::string type);

  JSIResource(
      engine::ID resourceId,
      std::string type,
      std::shared_ptr<const engine::Resource> resource);

  engine::ID resourceID() const {
    return resourceId_;
  }

  const std::string& type() const {
    return type_;
  }

  /// Returns the backing engine resource (may be nullptr if not set).
  std::shared_ptr<const engine::Resource> resource() const {
    return resource_;
  }

 private:
  std::unordered_map<std::string, js::getterFn> initGetters();

  facebook::jsi::Value getId(facebook::jsi::Runtime& rt);
  facebook::jsi::Value getType(facebook::jsi::Runtime& rt);

  engine::ID resourceId_;
  std::string type_;
  std::shared_ptr<const engine::Resource> resource_;
};

} // namespace diamond::js
