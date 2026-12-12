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

#import <Foundation/Foundation.h>

#import <Model/DEIdentifier.h>
#import <diamond/jscore/JSIFunctionalClass.h>

namespace diamond::editor::scripting {
class Component;

class Connection final : public js::JSIFunctionalClass {
public:
  explicit Connection(DEIdentifier portID, DEIdentifier patchID, std::weak_ptr<Component> component)
    : js::JSIFunctionalClass(
        "Connection",
        {
          // Set Available Getters:
          {"port", [this](auto &&PH1) { return getPort(std::forward<decltype(PH1)>(PH1)); }},
          {"patchOrLayer", [this](auto &&PH1) { return getPatch(std::forward<decltype(PH1)>(PH1)); }},
        },
        {})
    , portID_(portID)
    , patchID_(patchID)
    , component_(std::move(component))
  {
  }

private:
#pragma mark - Members
  DEIdentifier portID_;
  DEIdentifier patchID_;
  const std::weak_ptr<Component> component_;

#pragma mark - Methods
  facebook::jsi::Value getPort(facebook::jsi::Runtime &);
  facebook::jsi::Value getPatch(facebook::jsi::Runtime &);
};
} // namespace diamond::editor::scripting
