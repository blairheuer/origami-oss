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

#include <memory>

#import <Foundation/Foundation.h>

#import <Model/DEIdentifier.h>
#import <diamond/jscore/JSIFunctionalClass.h>

@class DEPortModel;

namespace diamond::editor::scripting {
class PatchInstance;
class Composition;

class Port final : public js::JSIFunctionalClass, public std::enable_shared_from_this<Port> {
public:
  explicit Port(DEPortModel *port, std::weak_ptr<PatchInstance> patchInstance, bool isInput)
    : js::JSIFunctionalClass("Port", initGetters(), initSetters())
    , port_(port)
    , patchInstance_(std::move(patchInstance))
    , isInput_(isInput)
  {
  }

  explicit Port(DEPortModel *port, std::weak_ptr<Component> component, bool isInput)
    : js::JSIFunctionalClass("Port", initGetters(), initSetters())
    , port_(port)
    , component_(std::move(component))
    , isInput_(isInput)
  {
  }

private:
#pragma mark - Members
  DEPortModel *port_;
  const std::weak_ptr<PatchInstance> patchInstance_;
  const std::weak_ptr<Component> component_;
  const bool isInput_;

#pragma mark - Methods

  std::unordered_map<std::string, js::getterFn> initGetters()
  {
    return {
      {"name", [this](auto &&PH1) { return getName(std::forward<decltype(PH1)>(PH1)); }},
      {"tag", [this](auto &&PH1) { return getTag(std::forward<decltype(PH1)>(PH1)); }},
      {"tagName", [this](auto &&PH1) { return getTagName(std::forward<decltype(PH1)>(PH1)); }},
      {"value", [this](auto &&PH1) { return getValue(std::forward<decltype(PH1)>(PH1)); }},
      {"type", [this](auto &&PH1) { return getType(std::forward<decltype(PH1)>(PH1)); }},
      {"about", [this](auto &&PH1) { return getAbout(std::forward<decltype(PH1)>(PH1)); }},
      {"category", [this](auto &&PH1) { return getCategory(std::forward<decltype(PH1)>(PH1)); }},
      {"enumOptions", [this](auto &&PH1) { return getEnumOptions(std::forward<decltype(PH1)>(PH1)); }},
      {"hasConnection", [this](auto &&PH1) { return getHasConnection(std::forward<decltype(PH1)>(PH1)); }},
      {"incomingConnections", [this](auto &&PH1) { return getIncomingConnections(std::forward<decltype(PH1)>(PH1)); }},
      {"outgoingConnections", [this](auto &&PH1) { return getOutgoingConnections(std::forward<decltype(PH1)>(PH1)); }},
    };
  }

  std::unordered_map<std::string, js::setterFn> initSetters()
  {
    return {
      {"value",
       [this](auto &&PH1, auto &&PH2) {
         setValue(std::forward<decltype(PH1)>(PH1), std::forward<decltype(PH2)>(PH2));
       }},
    };
  }

  facebook::jsi::Value getName(facebook::jsi::Runtime &);
  facebook::jsi::Value getTag(facebook::jsi::Runtime &);
  facebook::jsi::Value getTagName(facebook::jsi::Runtime &);
  facebook::jsi::Value getValue(facebook::jsi::Runtime &);
  facebook::jsi::Value getType(facebook::jsi::Runtime &);
  facebook::jsi::Value getAbout(facebook::jsi::Runtime &);
  facebook::jsi::Value getCategory(facebook::jsi::Runtime &);
  facebook::jsi::Value getEnumOptions(facebook::jsi::Runtime &);
  facebook::jsi::Value getHasConnection(facebook::jsi::Runtime &);
  facebook::jsi::Value getIncomingConnections(facebook::jsi::Runtime &);
  facebook::jsi::Value getOutgoingConnections(facebook::jsi::Runtime &);

  void setValue(facebook::jsi::Runtime &, const facebook::jsi::Value &);
};
} // namespace diamond::editor::scripting
