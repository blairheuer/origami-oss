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

#include <functional>
#include <memory>
#include <string>

#import <Foundation/Foundation.h>

#import <Model/DEIdentifier.h>
#import <diamond/jscore/JSIFunctionalClass.h>
#import <folly/container/F14Map.h>

@class DEComposition;
@class DEEditor;
@class DEPortValuesManager;
@class DEResourceManager;
@class DEResourceInfo;

namespace diamond::editor::scripting {
class Component;
class Resource;

class Composition final : public js::JSIFunctionalClass, public std::enable_shared_from_this<Composition> {
public:
  explicit Composition(DEEditor *editor)
    : js::JSIFunctionalClass(
        "Composition",
        {
          // Set Available Getters:
          {"root", [this](auto &&PH1) { return getRoot(std::forward<decltype(PH1)>(PH1)); }},
          {"documentComponents",
           [this](auto &&PH1) { return getDocumentComponents(std::forward<decltype(PH1)>(PH1)); }},
          {"commit", [this](auto &&PH1) { return commitPendingChanges(std::forward<decltype(PH1)>(PH1)); }},
          {"selectedPatchesAndLayers",
           [this](auto &&PH1) { return selectedPatches(std::forward<decltype(PH1)>(PH1)); }},
          // TODO: "externalComponents"
        },
        {})
    , editor_(editor)
  {
  }

  /// Needs to call this method before starting to execute scripts to hook Document methods to this object.
  void installOnRuntime(facebook::jsi::Runtime &rt);

  DEPortValuesManager *portValuesManager() const;
  DEResourceManager *resourceManager() const;
  DEComposition *composition() const;

  void addProspectiveResource(std::shared_ptr<Resource> resource);

  void commit(std::function<void(bool, std::string)> completionCallback);

  /// Needed to check if there's a commit operation currently running.
  bool hasPendingTasks() const;

private:
#pragma mark - Members
  DEEditor *editor_;
  std::shared_ptr<Component> rootComponent_;
  folly::F14FastMap<std::string, std::shared_ptr<Component>> mapOfDocumentComponents_;
  folly::F14FastMap<DEIdentifier, std::shared_ptr<Resource>> prospectiveResources_;
  bool commitInProgress_ {false};

#pragma mark - Methods
  void updateUploadedResources(NSArray<DEResourceInfo *> *completedResources);
  void finishSendingInsertionModel(NSArray<DEResourceInfo *> *completedResources,
                                   std::function<void(bool, std::string)> completionCallback);
  facebook::jsi::Value getRoot(facebook::jsi::Runtime &);
  facebook::jsi::Value getDocumentComponents(facebook::jsi::Runtime &);
  facebook::jsi::Value commitPendingChanges(facebook::jsi::Runtime &);
  facebook::jsi::Value selectedPatches(facebook::jsi::Runtime &);

  void _buildRootIfNeeded();
  void _buildDocComponentsIfNeeded();
};
} // namespace diamond::editor::scripting
