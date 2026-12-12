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

#import "Component.h"

#import <EngineTypeAdapter/objc_interop.h>
#import <Model/DELayer.h>
#import <Model/DELayer+Utils.h>
#import <Model/DELayerHierarchy.h>
#import <Model/DEPatchEditorData.h>
#import <Model/DEPatchGraph.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPatchModel+Classifications.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEPatchModel+Utils.h>
#import <Model/DEPortModel+Classifications.h>
#import <Utils/NSArray+DAdditions.h>
#import <folly/MapUtil.h>

#import "Composition.h"
#import "PatchInstance.h"
#import "Port.h"

namespace diamond::editor::scripting {
using namespace facebook::jsi;
using namespace facebook::hermes;

void Component::_buildMapOfPatchesIfNeeded()
{
  if (!mapUninitialized_) {
    return;
  }

  __block folly::F14FastMap<DEIdentifier, NSUInteger> positionInPatchArray;
  __block folly::F14FastMap<DEIdentifier, std::shared_ptr<PatchInstance>> mapOfPatches;

  [container_.patchGraph.patches
    enumerateObjectsUsingBlock:^(DEPatchInstance *_Nonnull instance, NSUInteger idx, BOOL *_Nonnull stop) {
      // Skip hidden patches.
      if (instance.editorData.hidden) {
        return;
      }
      if (instance.isLayer) {
        positionInPatchArray.emplace(instance.identifier, idx);
      } else {
        mapOfPatches.emplace(instance.identifier,
                             std::make_shared<PatchInstance>(instance, weak_from_this(), nil, false));
      }
    }];

  auto patches = container_.patchGraph.patches;
  [container_.layerHierarchy enumerateChildren:^(DELayer *_Nonnull child,
                                                 DELayer *_Nonnull parent,
                                                 DELayer *_Nullable maskedBy,
                                                 NSUInteger level,
                                                 BOOL *_Nonnull stop) {
    auto patchIdx = folly::get_default(positionInPatchArray, child.identifier, NSNotFound);
    if (patchIdx == NSNotFound) {
      return;
    }
    auto instance = patches[patchIdx];
    if (instance) {
      mapOfPatches.emplace(instance.identifier,
                           std::make_shared<PatchInstance>(instance, weak_from_this(), child, maskedBy != nil));
    }
  }];

  mapOfPatches_ = std::move(mapOfPatches);
  mapUninitialized_ = false;
}

std::vector<std::shared_ptr<PatchInstance>> Component::patchesWithPendingChanges() const
{
  std::vector<std::shared_ptr<PatchInstance>> updatedPatches;
  for (const auto &[_, instance] : mapOfPatches_) {
    if (instance->hasPendingChanges()) {
      updatedPatches.push_back(instance);
    }
  }
  return updatedPatches;
}

std::shared_ptr<PatchInstance> Component::getPatchForId(DEIdentifier identifier)
{
  _buildMapOfPatchesIfNeeded();
  return folly::get_default(mapOfPatches_, identifier, nullptr);
}

std::string Component::jsClassName() const
{
  return isRoot_ ? "Root" : "Component";
}

std::weak_ptr<Composition> Component::composition() const
{
  return weakComposition_;
}

DEPatchContainer *Component::container() const
{
  return container_;
}

Value Component::getSublayersForLayer(Runtime &rt, DELayer *layer) const
{
  // We need to reverse the layers to make it look the same as in the product.
  // TODO: However this might be slightly inneficient, we could just do it on O(N) rather than O(2N) not that the constant matters much.
  auto layers = [[layer.allLayers reverseObjectEnumerator] allObjects];
  auto array = Array(rt, layers.count);
  for (NSInteger i = 0; i < layers.count; i++) {
    auto l = layers[i];
    std::shared_ptr<PatchInstance> instance = folly::get_default(mapOfPatches_, l.identifier, nullptr);
    if (instance) {
      array.setValueAtIndex(rt, i, Object::createFromHostObject(rt, instance));
    }
  }

  return {rt, array};
}

Value Component::getName(Runtime &rt)
{
  if (isRoot_) {
    return String::createFromUtf8(rt, "Root");
  }
  return String::createFromUtf8(rt, diamond::fromNSString(container_.name));
}

Value Component::getClassId(Runtime &rt)
{
  if (isRoot_) {
    // TODO: Should we be more lenient here?
    throw JSError(rt, "Error, the root does not have a classIdentifier");
  }
  return String::createFromUtf8(rt, diamond::fromNSString(container_.prototype));
}

Value Component::getInputs(Runtime &rt)
{
  if (isRoot_) {
    // TODO: Should we be more lenient here?
    throw JSError(rt, "Error, the root does not have inputs nor outputs");
  }
  auto inputs = container_.visibleInputs;
  auto array = Array(rt, inputs.count);
  for (NSInteger i = 0; i < inputs.count; i++) {
    DEPortModel *port = inputs[i];
    auto newHostObject = std::make_shared<Port>(port, weak_from_this(), true);
    array.setValueAtIndex(rt, i, Object::createFromHostObject(rt, newHostObject));
  }
  return {rt, array};
}

Value Component::getOutputs(Runtime &rt)
{
  if (isRoot_) {
    // TODO: Should we be more lenient here?
    throw JSError(rt, "Error, the root does not have inputs nor outputs");
  }
  auto outputs = container_.visibleOutputs;
  auto array = Array(rt, outputs.count);
  for (NSInteger i = 0; i < outputs.count; i++) {
    DEPortModel *port = outputs[i];
    auto newHostObject = std::make_shared<Port>(port, weak_from_this(), false);
    array.setValueAtIndex(rt, i, Object::createFromHostObject(rt, newHostObject));
  }
  return {rt, array};
}

Value Component::getisLayer(Runtime &rt)
{
  return {static_cast<bool>(container_.isLayer)};
}

Value Component::getPatches(Runtime &rt)
{
  _buildMapOfPatchesIfNeeded();

  auto patches = [container_.patchGraph.patches filter:^BOOL(DEPatchInstance *_Nonnull obj) {
    return !obj.isLayer;
  }];

  auto array = Array(rt, patches.count);
  for (NSInteger i = 0; i < patches.count; i++) {
    auto patch = patches[i];
    std::shared_ptr<PatchInstance> instance = folly::get_default(mapOfPatches_, patch.identifier, nullptr);
    if (instance) {
      array.setValueAtIndex(rt, i, Object::createFromHostObject(rt, instance));
    }
  }
  return {rt, array};
}

Value Component::getLayers(Runtime &rt)
{
  _buildMapOfPatchesIfNeeded();

  auto layers = [[container_.layerHierarchy.root.allLayers reverseObjectEnumerator] allObjects];

  auto array = Array(rt, layers.count);
  for (NSInteger i = 0; i < layers.count; i++) {
    auto layer = layers[i];
    std::shared_ptr<PatchInstance> instance = folly::get_default(mapOfPatches_, layer.identifier, nullptr);
    if (instance) {
      array.setValueAtIndex(rt, i, Object::createFromHostObject(rt, instance));
    }
  }
  return {rt, array};
}

Value Component::getFlatLayers(Runtime &rt)
{
  _buildMapOfPatchesIfNeeded();

  auto layers = [container_.patchGraph.patches filter:^BOOL(DEPatchInstance *_Nonnull obj) {
    return obj.isLayer;
  }];

  auto array = Array(rt, layers.count);
  for (NSInteger i = 0; i < layers.count; i++) {
    auto layer = layers[i];
    std::shared_ptr<PatchInstance> instance = folly::get_default(mapOfPatches_, layer.identifier, nullptr);
    if (instance) {
      array.setValueAtIndex(rt, i, Object::createFromHostObject(rt, instance));
    }
  }
  return {rt, array};
}

Value Component::getPatchesAndFlatLayers(Runtime &rt)
{
  _buildMapOfPatchesIfNeeded();
  auto array = Array(rt, mapOfPatches_.size());
  NSInteger i = 0;
  for (auto const &[key, instance] : mapOfPatches_) {
    array.setValueAtIndex(rt, i++, Object::createFromHostObject(rt, instance));
  }
  return {rt, array};
}
} // namespace diamond::editor::scripting
