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

#include "JSIFunctionalClass.h"

#include <set>

namespace diamond::js {
using namespace facebook::jsi;
using namespace facebook::hermes;

Value JSIFunctionalClass::get(Runtime& rt, const PropNameID& propName) {
  auto name = propName.utf8(rt);
  auto fnIt = getters_.find(name);
  if (fnIt != getters_.end()) {
    return fnIt->second(rt);
  }
  return facebook::jsi::Value::undefined();
}

void JSIFunctionalClass::set(
    Runtime& rt,
    const PropNameID& propName,
    const Value& value) {
  auto name = propName.utf8(rt);
  auto fnIt = setters_.find(name);
  if (fnIt != setters_.end()) {
    fnIt->second(rt, value);
  }
}

std::vector<PropNameID> JSIFunctionalClass::getPropertyNames(Runtime& rt) {
  std::vector<facebook::jsi::PropNameID> props;
  std::set<std::string> propKeys;

  // Add the keys from getters and setters into a set first to ensure
  // uniqueness.
  for (const auto& [key, _] : getters_) {
    propKeys.insert(key);
  }

  for (const auto& [key, _] : setters_) {
    propKeys.insert(key);
  }

  // Now we can create the vector of props.
  props.reserve(propKeys.size());
  for (const auto& key : propKeys) {
    props.emplace_back(facebook::jsi::PropNameID::forUtf8(rt, key));
  }

  return props;
}

std::string JSIFunctionalClass::jsClassName() const {
  return className_;
}

bool JSIFunctionalClass::hasGetterForProperty(std::string prop) const {
  auto fnIt = getters_.find(prop);
  return (fnIt != getters_.end());
}

bool JSIFunctionalClass::hasSetterForProperty(std::string prop) const {
  auto fnIt = setters_.find(prop);
  return (fnIt != setters_.end());
}
} // namespace diamond::js
