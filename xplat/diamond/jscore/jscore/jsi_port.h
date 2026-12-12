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

#include <string>
#include <vector>

#include <diamond/foundation/type_info.h>
#include <diamond/foundation/types.h>
#include <diamond/foundation/value.h>
#include <hermes/hermes.h>

namespace diamond::js {

/// Class that represents a port that comes from Hermes Runtime.
class JSIPort {
 public:
  JSIPort(const facebook::jsi::Object& obj, facebook::jsi::Runtime& rt);
  const std::string& name() const;
  engine::PortTag tag() const;
  bool isVariant() const;
  const engine::TypeInfo& typeInfo() const;
  const engine::Value& defaultValue() const;
  const std::vector<std::string>& enumOptions() const;

  bool operator==(const JSIPort& other) const;

 private:
  std::string name_;
  engine::PortTag tag_;
  bool isVariant_ = false;
  engine::TypeInfo typeInfo_;
  engine::Value defaultValue_;
  std::vector<std::string> enumOptions_;
};

} // namespace diamond::js
