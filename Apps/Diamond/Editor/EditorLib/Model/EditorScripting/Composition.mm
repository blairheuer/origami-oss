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

#import "Composition.h"

#import <EditorLib/DEEditor.h>
#import <EditorLib/DEEditorFocus+Helpers.h>
#import <EditorLib/DEInsertionModel+ConnectionMutations.h>
#import <EditorLib/DEInsertionModel+LayerGroupingMutations.h>
#import <EditorLib/DEInsertionModel+LayerToggleMutations.h>
#import <EditorLib/DEInsertionModel+Mutations.h>
#import <EditorLib/DEInsertionModel+Resources.h>
#import <EditorLib/DEModelController.h>
#import <EditorLib/DEResourceManager.h>
#import <EngineTypeAdapter/objc_interop.h>
#import <Model/DEComposition.h>
#import <Model/DEPatchModel.h>
#import <Model/DEResourceInfo.h>
#import <Model/DIdentifierMutableDictionary.h>
#import <folly/MapUtil.h>

#import "Component.h"
#import "HostTypes.h"
#import "PatchInstance.h"

@class DEComposition;
@class DEPortValuesManager;
@class DEResourceManager;

namespace diamond::editor::scripting {
using namespace facebook::jsi;
using namespace facebook::hermes;

void Composition::installOnRuntime(facebook::jsi::Runtime &runtime)
{
  auto Document = Object::createFromHostObject(runtime, shared_from_this());
  runtime.global().setProperty(runtime, "document", Document);
}

DEPortValuesManager *Composition::portValuesManager() const
{
  return editor_.modelController.portValuesManager;
}

DEResourceManager *Composition::resourceManager() const
{
  return editor_.modelController.resourceManager;
}

DEComposition *Composition::composition() const
{
  return editor_.modelController.composition;
}

void Composition::_buildRootIfNeeded()
{
  if (nullptr == rootComponent_) {
    rootComponent_ = std::make_shared<Component>(composition().root, true, weak_from_this());
  }
}

void Composition::_buildDocComponentsIfNeeded()
{
  // If the map of Document components is empty rebuild it
  // NOTE: If the composition doesn't have document components this will be true all the time, but the 'cost' is minimal, since it has nothing to really build.
  if (mapOfDocumentComponents_.empty()) {
    __block folly::F14FastMap<std::string, std::shared_ptr<Component>> mapOfDocumentComponents;
    for (DEComponent *const component in composition().documentComponents) {
      mapOfDocumentComponents.emplace(fromNSString(component.prototype),
                                      std::make_shared<Component>(component, false, weak_from_this()));
    }
    mapOfDocumentComponents_ = std::move(mapOfDocumentComponents);
  }
}

Value Composition::getRoot(Runtime &rt)
{
  _buildRootIfNeeded();
  return Object::createFromHostObject(rt, rootComponent_);
}

Value Composition::getDocumentComponents(Runtime &rt)
{
  _buildDocComponentsIfNeeded();
  auto array = Array(rt, mapOfDocumentComponents_.size());
  NSInteger i = 0;
  for (const auto &[_, value] : mapOfDocumentComponents_) {
    array.setValueAtIndex(rt, i, Object::createFromHostObject(rt, value));
    i++;
  }

  return {rt, array};
}

Value Composition::selectedPatches(Runtime &rt)
{
  std::shared_ptr<Component> currentComponent = nullptr;
  auto currentContainer = editor_.currentContainer;
  if (currentContainer.isRoot) {
    _buildRootIfNeeded();
    currentComponent = rootComponent_;
  } else {
    _buildDocComponentsIfNeeded();
    currentComponent = folly::get_default(mapOfDocumentComponents_, fromNSString(currentContainer.prototype), nullptr);
  }

  if (!currentComponent) {
    return Value::null();
  }

  auto selectedPatches = editor_.focus.selectedPatches;
  auto array = Array(rt, selectedPatches.count);
  for (NSInteger i = 0; i < selectedPatches.count; i++) {
    NSNumber *identifierObj = selectedPatches[i];
    auto patchInstance = currentComponent->getPatchForId(identifierObj.deIdentifierValue);
    if (patchInstance) {
      array.setValueAtIndex(rt, i, Object::createFromHostObject(rt, patchInstance));
    }
  }

  return {rt, array};
}

Value Composition::commitPendingChanges(Runtime &rt)
{
  return Function::createFromHostFunction(rt,
                                          PropNameID::forAscii(rt, "commit"),
                                          1,
                                          [this](Runtime &rt, const Value &thisVal, const Value *args, size_t count) {
                                            std::shared_ptr<Object> userCallbackRef = nullptr;
                                            if (count > 0) {
                                              if (!args[0].isObject()) {
                                                throw JSError(rt, "parameter must be a callback function");
                                              }

                                              auto funcParam = args[0].getObject(rt);

                                              if (funcParam.isFunction(rt)) {
                                                userCallbackRef = std::make_shared<Object>(args[0].getObject(rt));
                                              }
                                            }

                                            commit([userCallbackRef, &rt](bool success, std::string err) {
                                              if (userCallbackRef) {
                                                auto errValue =
                                                  !err.empty() ? String::createFromUtf8(rt, err) : Value::null();
                                                userCallbackRef->asFunction(rt).call(rt, Value(success), errValue);
                                              }
                                            });
                                            return Value::undefined();
                                          });
}

void Composition::updateUploadedResources(NSArray<DEResourceInfo *> *completedResources)
{
  for (DEResourceInfo *info in completedResources) {
    std::shared_ptr<Resource> resource = folly::get_default(prospectiveResources_, info.opaque, nullptr);
    if (resource) {
      resource->promoteToUploadedResource(info);
    }
  }
}

void Composition::finishSendingInsertionModel(NSArray<DEResourceInfo *> *completedResources,
                                              std::function<void(bool, std::string)> completionCallback)
{
  DIdentifierMutableDictionary<DEValue *> *values = [DIdentifierMutableDictionary new];
  DIdentifierMutableDictionary<DEResourceInfo *> *resources = [DIdentifierMutableDictionary new];
  DEComponentAndValues *rootContainer =
    [[DEComponentAndValues alloc] initWithMain:static_cast<DEComponent *>(composition().root)
                                  staticValues:[DIdentifierDictionary new]
                                     resources:[DIdentifierDictionary new]];

  {
    _buildRootIfNeeded();
    auto patchesWithChanges = rootComponent_->patchesWithPendingChanges();
    for (const auto &instance : patchesWithChanges) {
      rootContainer = instance->updatedContainerWithChanges(rootContainer);
    }
    [values addEntriesFrom:rootContainer.staticValues];
    [resources addEntriesFrom:rootContainer.resources];
  }

  NSMutableDictionary<NSString *, DEComponent *> *changedComponents = [NSMutableDictionary dictionary];
  bool componentsHaveBeenUpdated = false;
  for (const auto &[k, component] : mapOfDocumentComponents_) {
    auto patchesWithChanges = component->patchesWithPendingChanges();
    if (patchesWithChanges.empty()) {
      continue;
    }
    componentsHaveBeenUpdated = true;
    NSString *key = toNSString(k);
    auto docComponent = [composition() documentComponentWithPrototype:key];
    if (!docComponent) {
      continue;
    }
    DEComponentAndValues *docContainer = [[DEComponentAndValues alloc] initWithMain:docComponent
                                                                       staticValues:[DIdentifierDictionary new]
                                                                          resources:[DIdentifierDictionary new]];

    for (const auto &instance : patchesWithChanges) {
      docContainer = instance->updatedContainerWithChanges(docContainer);
    }
    [values addEntriesFrom:docContainer.staticValues];
    [resources addEntriesFrom:docContainer.resources];
    [changedComponents setObject:docContainer.component forKey:key];
  }

  DEInsertionModel *im = [DEInsertionModel
               modelWithPatch:rootContainer.component
                       values:values.immutableCopy
          focusAfterInsertion:nil
                    resources:[completedResources arrayByAddingObjectsFromArray:resources.immutableCopy.allValues]
                  canvasState:DEIdentifierInvalid
                 undoBehavior:DEUndoBehaviorCreateUndoPoint
    componentConflictBehavior:DEComponentConflictBehaviorFail
           portValuesToRemove:nil
           insertedComponents:nil
            changedComponents:componentsHaveBeenUpdated ? changedComponents : nil
    changedExternalComponents:nil
            deletedComponents:nil];

  NSError *err;
  const BOOL success = [editor_.modelController insertInsertionModel:im priorityRenderer:nil error:&err];
  commitInProgress_ = false;
  if (success && !err) {
    completionCallback(true, "");
    // After the update we need to invalidate our previous state.
    rootComponent_ = nullptr;
    mapOfDocumentComponents_.clear();
    // When the resources are finalized, update the prospective resource Host Objects to be promoted as just Resources.
    updateUploadedResources(completedResources);
    prospectiveResources_.clear();
  } else {
    completionCallback(false, fromNSString(err.description));
  }
}

void Composition::commit(std::function<void(bool, std::string)> completionCallback)
{
  // Don't try to process a commit action without being finished with the prev one.
  if (commitInProgress_) {
    completionCallback(false, "Error: Trying to submit a commit while another one is in progress");
    return;
  }

  commitInProgress_ = true;

  // Collect the Prospective Resources
  NSMutableArray<DEProspectiveResource *> *prospectiveResources = [NSMutableArray array];
  for (const auto &[_, resource] : prospectiveResources_) {
    if (auto pr = resource->asProspectiveResource()) {
      [prospectiveResources addObject:pr];
    }
  }

  if (prospectiveResources.count == 0) {
    finishSendingInsertionModel(@[], completionCallback);
    return;
  }

  auto weakSelf = weak_from_this();
  // Upload the resources to the engine and to the Resource Manager.
  auto resourceManager = editor_.modelController.resourceManager;
  [resourceManager
    resolveProspectiveResources:prospectiveResources
                     completion:^(NSArray<DEResourceInfo *> *processedResources,
                                  NSDictionary<NSNumber *, DEValue *> *valuesByOpaque,
                                  NSArray<DEProspectiveResource *> *failures) {
                       dispatch_async(dispatch_get_main_queue(), ^{
                         if (auto strongSelf = weakSelf.lock()) {
                           strongSelf->finishSendingInsertionModel(processedResources, completionCallback);
                         }
                       });
                     }];
}

bool Composition::hasPendingTasks() const
{
  return commitInProgress_;
}

void Composition::addProspectiveResource(std::shared_ptr<Resource> resource)
{
  prospectiveResources_.emplace(resource->opaque(), resource);
}
} // namespace diamond::editor::scripting
