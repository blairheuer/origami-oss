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
#include <optional>

#import <Foundation/Foundation.h>

#import <Model/DEIdentifier.h>
#import <Model/DIdentifierMutableDictionary.h>
#import <diamond/foundation/types.h>
#import <diamond/foundation/unstructured.h>
#import <diamond/jscore/JSIFunctionalClass.h>

@class DEComponentAndValues;
@class DELayer;
@class DEPatchInstance;
@class DEValue;

namespace diamond::editor::scripting {
class Component;

class PatchInstance final : public js::JSIFunctionalClass, public std::enable_shared_from_this<PatchInstance> {
public:
  explicit PatchInstance(DEPatchInstance *instance,
                         std::weak_ptr<Component> component,
                         DELayer *_Nullable layerHierarchy,
                         bool isMask)
    : js::JSIFunctionalClass(
        "PatchInstance",
        {
          // Set Available Getters:
          {"name", [this](auto &&PH1) { return getName(std::forward<decltype(PH1)>(PH1)); }},
          {"classIdentifier", [this](auto &&PH1) { return getClassId(std::forward<decltype(PH1)>(PH1)); }},
          {"inputs", [this](auto &&PH1) { return getInputs(std::forward<decltype(PH1)>(PH1)); }},
          {"outputs", [this](auto &&PH1) { return getOutputs(std::forward<decltype(PH1)>(PH1)); }},
          {"isLayer", [this](auto &&PH1) { return getisLayer(std::forward<decltype(PH1)>(PH1)); }},
          {"inputByTag", [this](auto &&PH1) { return getInputByTag(std::forward<decltype(PH1)>(PH1)); }},
          {"sublayers", [this](auto &&PH1) { return getSubLayers(std::forward<decltype(PH1)>(PH1)); }},
          {"graphPosition", [this](auto &&PH1) { return getGraphPosition(std::forward<decltype(PH1)>(PH1)); }},
          {"lockedLayer", [this](auto &&PH1) { return getLockedLayer(std::forward<decltype(PH1)>(PH1)); }},
          {"expandedGroup", [this](auto &&PH1) { return getExpandedGroup(std::forward<decltype(PH1)>(PH1)); }},
          {"isMask", [this](auto &&PH1) { return getIsMask(std::forward<decltype(PH1)>(PH1)); }},
          {"metadata", [this](auto &&PH1) { return getMetadata(std::forward<decltype(PH1)>(PH1)); }},
        },
        {
          // Set Available Setters:
          {"name",
           [this](auto &&PH1, auto &&PH2) {
             setName(std::forward<decltype(PH1)>(PH1), std::forward<decltype(PH2)>(PH2));
           }},
          {"graphPosition",
           [this](auto &&PH1, auto &&PH2) {
             setGraphPosition(std::forward<decltype(PH1)>(PH1), std::forward<decltype(PH2)>(PH2));
           }},
          {"lockedLayer",
           [this](auto &&PH1, auto &&PH2) {
             setLockedLayer(std::forward<decltype(PH1)>(PH1), std::forward<decltype(PH2)>(PH2));
           }},
          {"expandedGroup",
           [this](auto &&PH1, auto &&PH2) {
             setExpandedGroup(std::forward<decltype(PH1)>(PH1), std::forward<decltype(PH2)>(PH2));
           }},
          {"metadata",
           [this](auto &&PH1, auto &&PH2) {
             setMetadata(std::forward<decltype(PH1)>(PH1), std::forward<decltype(PH2)>(PH2));
           }},
        })
    , instance_(instance)
    , weakContainer_(std::move(component))
    , layerHierarchy_(layerHierarchy)
    , isMask_(isMask)
    , values_([DIdentifierMutableDictionary new])
  {
  }

  facebook::jsi::Value get(facebook::jsi::Runtime &, const facebook::jsi::PropNameID &name) override;

  std::string jsClassName() const override;

  std::weak_ptr<Component> container() const;

  DEPatchInstance *patchInstance() const;

  bool hasPendingChanges() const;

  DEComponentAndValues *updatedContainerWithChanges(DEComponentAndValues *initialContainer) const;

  void setValue(DEIdentifier identifier, DEValue *_Nullable value);

  DEValue *_Nullable getValue(DEIdentifier);

private:
#pragma mark - Members
  DEPatchInstance *instance_;
  const std::weak_ptr<Component> weakContainer_;
  DELayer *layerHierarchy_;
  const bool isMask_;
#pragma mark - Modified Members
  std::optional<std::string> name_;
  std::optional<diamond::engine::FloatVec2> graphPosition_;
  std::optional<bool> lockedLayer_;
  std::optional<bool> expandedGroup_;
  std::optional<diamond::engine::Unstructured> metadata_;
  DIdentifierMutableDictionary<DEValue *> *values_;

#pragma mark - Methods
  facebook::jsi::Value getName(facebook::jsi::Runtime &);
  facebook::jsi::Value getClassId(facebook::jsi::Runtime &);
  facebook::jsi::Value getInputs(facebook::jsi::Runtime &);
  facebook::jsi::Value getOutputs(facebook::jsi::Runtime &);
  facebook::jsi::Value getisLayer(facebook::jsi::Runtime &);
  facebook::jsi::Value getInputByTag(facebook::jsi::Runtime &);
  facebook::jsi::Value getSubLayers(facebook::jsi::Runtime &);
  facebook::jsi::Value getGraphPosition(facebook::jsi::Runtime &);
  facebook::jsi::Value getLockedLayer(facebook::jsi::Runtime &);
  facebook::jsi::Value getExpandedGroup(facebook::jsi::Runtime &);
  facebook::jsi::Value getIsMask(facebook::jsi::Runtime &);
  facebook::jsi::Value getMetadata(facebook::jsi::Runtime &);

  void setName(facebook::jsi::Runtime &, const facebook::jsi::Value &);
  void setGraphPosition(facebook::jsi::Runtime &, const facebook::jsi::Value &);
  void setLockedLayer(facebook::jsi::Runtime &, const facebook::jsi::Value &);
  void setExpandedGroup(facebook::jsi::Runtime &, const facebook::jsi::Value &);
  void setMetadata(facebook::jsi::Runtime &, const facebook::jsi::Value &);
};
} // namespace diamond::editor::scripting
