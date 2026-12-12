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
#include <unordered_map>
#include <utility>

#include <diamond/jsiconsole/LoggableHostObject.h>
#include <hermes/hermes.h>

namespace diamond::js {
using getterFn = std::function<facebook::jsi::Value(facebook::jsi::Runtime&)>;
using setterFn =
    std::function<void(facebook::jsi::Runtime&, const facebook::jsi::Value&)>;

/// This class is meant to be "Derived".
/// The derived classes need to provide a map of property-function for all its
/// getters and setters so this class overrides the HostObject methods to expose
/// those to the JS side.
class JSIFunctionalClass : public LoggableHostObject {
 public:
  facebook::jsi::Value get(
      facebook::jsi::Runtime& rt,
      const facebook::jsi::PropNameID& propName) override;

  void set(
      facebook::jsi::Runtime&,
      const facebook::jsi::PropNameID& name,
      const facebook::jsi::Value& value) override;

  std::vector<facebook::jsi::PropNameID> getPropertyNames(
      facebook::jsi::Runtime& rt) override;

  std::string jsClassName() const override;

 protected:
  JSIFunctionalClass(
      std::string className,
      std::unordered_map<std::string, getterFn> getters,
      std::unordered_map<std::string, setterFn> setters)
      : className_(std::move(className)),
        getters_(std::move(getters)),
        setters_(std::move(setters)) {}

  bool hasGetterForProperty(std::string prop) const;
  bool hasSetterForProperty(std::string prop) const;

  std::string className_;
  std::unordered_map<std::string, getterFn> getters_;
  std::unordered_map<std::string, setterFn> setters_;
};
} // namespace diamond::js
