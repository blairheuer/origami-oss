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
#include <vector>

#import <Foundation/Foundation.h>

#import <Model/DEIdentifier.h>
#import <diamond/jscore/JSIFunctionalClass.h>
#import <folly/container/F14Map.h>

@class DELayer;
@class DEPatchContainer;

namespace diamond::editor::scripting {
class PatchInstance;
class Composition;

class Component final : public js::JSIFunctionalClass, public std::enable_shared_from_this<Component> {
public:
  explicit Component(DEPatchContainer *container, bool isRoot, std::weak_ptr<Composition> composition)
    : js::JSIFunctionalClass(
        "Component",
        {
          // Set Available Getters:
          {"name", [this](auto &&PH1) { return getName(std::forward<decltype(PH1)>(PH1)); }},
          {"classIdentifier", [this](auto &&PH1) { return getClassId(std::forward<decltype(PH1)>(PH1)); }},
          {"inputs", [this](auto &&PH1) { return getInputs(std::forward<decltype(PH1)>(PH1)); }},
          {"outputs", [this](auto &&PH1) { return getOutputs(std::forward<decltype(PH1)>(PH1)); }},
          {"isLayer", [this](auto &&PH1) { return getisLayer(std::forward<decltype(PH1)>(PH1)); }},
          {"patches", [this](auto &&PH1) { return getPatches(std::forward<decltype(PH1)>(PH1)); }},
          {"layers", [this](auto &&PH1) { return getLayers(std::forward<decltype(PH1)>(PH1)); }},
          {"flatLayers", [this](auto &&PH1) { return getFlatLayers(std::forward<decltype(PH1)>(PH1)); }},
          {"patchesAndFlatLayers",
           [this](auto &&PH1) { return getPatchesAndFlatLayers(std::forward<decltype(PH1)>(PH1)); }},
        },
        {})
    , container_(container)
    , isRoot_(isRoot)
    , weakComposition_(std::move(composition))
  {
  }

  std::string jsClassName() const override;

  std::weak_ptr<Composition> composition() const;

  facebook::jsi::Value getSublayersForLayer(facebook::jsi::Runtime &rt, DELayer *layer) const;

  std::shared_ptr<PatchInstance> getPatchForId(DEIdentifier identifier);

  DEPatchContainer *container() const;

  std::vector<std::shared_ptr<PatchInstance>> patchesWithPendingChanges() const;

private:
#pragma mark - Members
  bool mapUninitialized_ {true};
  folly::F14FastMap<DEIdentifier, std::shared_ptr<PatchInstance>> mapOfPatches_;
  DEPatchContainer *container_;
  const bool isRoot_;
  const std::weak_ptr<Composition> weakComposition_;

#pragma mark - Methods
  void _buildMapOfPatchesIfNeeded();
  facebook::jsi::Value getName(facebook::jsi::Runtime &);
  facebook::jsi::Value getClassId(facebook::jsi::Runtime &);
  facebook::jsi::Value getInputs(facebook::jsi::Runtime &);
  facebook::jsi::Value getOutputs(facebook::jsi::Runtime &);
  facebook::jsi::Value getisLayer(facebook::jsi::Runtime &);
  facebook::jsi::Value getPatches(facebook::jsi::Runtime &);
  facebook::jsi::Value getLayers(facebook::jsi::Runtime &);
  facebook::jsi::Value getFlatLayers(facebook::jsi::Runtime &);
  facebook::jsi::Value getPatchesAndFlatLayers(facebook::jsi::Runtime &);
};
} // namespace diamond::editor::scripting
