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

#include "capability.h"

#include <diamond/foundation/builtins.h>
#include <diamond/foundation/graph_generated.h>
#include <diamond/foundation/patch_kind_generated.h>

#include "builtin_to_prototype.h"

namespace diamond::engine {
// Add all the capability and prototype pairing. Please note a composition is
// considered to have a capability have any prototype paired with the capability
static const std::map<CapabilityType, std::set<std::string>>
    capabilityToPrototypesMap = {
        {CapabilityType::FB_LOGIN,
         {builtinToPrototype(Builtin::INTERNAL_FBAPP_INFO),
          builtinToPrototype(Builtin::FACEBOOK_LOGIN)}},
        {CapabilityType::CAMERA, {builtinToPrototype(Builtin::CAMERA)}},
        {CapabilityType::MICROPHONE, {builtinToPrototype(Builtin::MICROPHONE)}},
        {CapabilityType::LOCATION, {builtinToPrototype(Builtin::GPS)}},
        {CapabilityType::HAPTICS, {builtinToPrototype(Builtin::HAPTIC_PLAYER)}},
        {CapabilityType::MOTION, {builtinToPrototype(Builtin::MOTION)}},
        {CapabilityType::PHOTO_LIBRARY,
         {builtinToPrototype(Builtin::PHOTO_LIBRARY),
          builtinToPrototype(Builtin::PHOTO_ALBUMS),
          builtinToPrototype(Builtin::PHOTO_MEDIA_INFO)}},
        {CapabilityType::SOUND, {builtinToPrototype(Builtin::SOUND_PLAYER)}},
        {CapabilityType::NETWORK,
         {
             builtinToPrototype(Builtin::NETWORK_REQUEST),
             builtinToPrototype(Builtin::WEBSOCKET_CONNECT),
             builtinToPrototype(Builtin::WEBSOCKET_SEND),
             builtinToPrototype(Builtin::WEBSOCKET_RECEIVE),
         }},
        {CapabilityType::GAME_CONTROLLER,
         {builtinToPrototype(Builtin::GAME_CONTROLLER)}},
        {CapabilityType::MATERIAL_BLUR,
         {builtinToPrototype(Builtin::PRIVATE_BLUR_LAYER)}},
        {CapabilityType::BLUETOOTH,
         {
             builtinToPrototype(Builtin::BLUETOOTH_MANAGER),
             builtinToPrototype(Builtin::BLUETOOTH_DEVICE),
             builtinToPrototype(Builtin::BLUETOOTH_SEND),
             builtinToPrototype(Builtin::BLUETOOTH_RECEIVE),
         }}};

using CapabilityEachFn = std::function<void(const PatchF* patch, bool* stop)>;

static void enumerateSubpatches(
    const PatchF* patch,
    bool* stop,
    const CapabilityEachFn& each) {
  if (!patch || !patch->subpatches()) {
    return;
  }
  if (patch->kind() == PatchKind::BUILTIN_INSTANCE ||
      patch->kind() == PatchKind::COMPONENT_INSTANCE) {
    // Skip recursive search when it's a built in or component instance
    return;
  }

  for (const auto* const subpatch : *patch->subpatches()) {
    each(subpatch, stop);
    if (*stop) {
      return;
    }

    enumerateSubpatches(subpatch, stop, each);

    if (*stop) {
      return;
    }
  }
}

/// This version is used on cachedExternalComponents which has recursive
/// dependencies.
static void enumerateExternalComponentAndAllDependencies(
    const MapStringExternalComponent* externalComponentMap,
    bool* stop,
    const CapabilityEachFn& each) {
  if (externalComponentMap == nullptr) {
    return;
  }

  for (dflatbuffers::uoffset_t i = 0; i < externalComponentMap->value()->size();
       ++i) {
    if (const auto* mapPair = externalComponentMap->value()->Get(i)) {
      if (const auto* const externalComponent = mapPair->second()) {
        if (const auto* const container = externalComponent->container()) {
          each(container->patch(), stop);
          if (*stop) {
            return;
          }

          enumerateSubpatches(container->patch(), stop, each);
          if (*stop) {
            return;
          }
        }

        if (const auto* const deps = externalComponent->directDependencies()) {
          enumerateExternalComponentAndAllDependencies(deps, stop, each);
          if (*stop) {
            return;
          }
        }
      }
    }
  }
}

/// This version is used on externalComponents which is flat and does not have
/// recursive dependencies since they are all stored flat in this vector.
static void enumerateExternalComponents(
    const dflatbuffers::Vector<dflatbuffers::Offset<
        diamond::engine::ExternalComponentF>>* externalComponents,
    bool* stop,
    const CapabilityEachFn& each) {
  if (externalComponents == nullptr) {
    return;
  }

  for (dflatbuffers::uoffset_t i = 0; i < externalComponents->size(); ++i) {
    if (const auto* const externalComponent = externalComponents->Get(i)) {
      if (const auto* const container = externalComponent->container()) {
        each(container->patch(), stop);
        if (*stop) {
          return;
        }

        enumerateSubpatches(container->patch(), stop, each);
        if (*stop) {
          return;
        }
      }
    }
  }
}

static void enumerateDocumentComponents(
    const MapStringComponentAndValues* documentComponentsMap,
    bool* stop,
    const CapabilityEachFn& each) {
  if (documentComponentsMap == nullptr) {
    return;
  }

  for (dflatbuffers::uoffset_t i = 0;
       i < documentComponentsMap->value()->size();
       ++i) {
    if (const auto* mapPair = documentComponentsMap->value()->Get(i)) {
      if (const auto* const component = mapPair->second()) {
        each(component->patch(), stop);
        if (*stop) {
          return;
        }
        enumerateSubpatches(component->patch(), stop, each);
        if (*stop) {
          return;
        }
      }
    }
  }
}

static std::optional<CapabilityType> patchCapability(
    const PatchF* patch,
    std::set<CapabilityType> availableCapabilities) {
  if (patch->prototype() == nullptr) {
    return std::nullopt;
  }
  const auto& patchPrototype = patch->prototype()->str();

  for (const auto& capability : availableCapabilities) {
    const auto& map_pos = capabilityToPrototypesMap.find(capability);

    if (map_pos != capabilityToPrototypesMap.end()) {
      const auto& prototypes = map_pos->second;
      if (prototypes.find(patchPrototype) != prototypes.end()) {
        // Found a matched capability
        return capability;
      }
    }
  }

  return std::nullopt;
}

std::set<CapabilityType> getGraphCapabilities(
    const std::vector<uint8_t>& graph,
    const std::set<CapabilityType> availableCapability) {
  std::set<CapabilityType> capabilityToSearch = availableCapability;
  std::set<CapabilityType> foundCapabilities;

  const OrigamiFile* origamiFile = GetOrigamiFile(graph.data());
  const PatchF* root = origamiFile->root();

  const CapabilityEachFn lambda = [&capabilityToSearch, &foundCapabilities](
                                      const PatchF* patch, bool* stop) -> void {
    auto foundCapability = patchCapability(patch, capabilityToSearch);

    if (foundCapability.has_value()) {
      // If capability is found, then we want to stop searching it
      foundCapabilities.insert(*foundCapability);
      capabilityToSearch.erase(*foundCapability);
    }

    if (capabilityToSearch.empty()) {
      // Stop search completely if we already found all the capability
      *stop = true;
    }
  };

  bool stop = false;

  // Root
  enumerateSubpatches(root, &stop, lambda);

  // Document Components
  if (!stop) {
    enumerateDocumentComponents(
        origamiFile->documentComponents(), &stop, lambda);
  }

  // External Components (stored in cachedExternalComponents recursively)
  if (!stop) {
    enumerateExternalComponentAndAllDependencies(
        origamiFile->cachedExternalComponents(), &stop, lambda);
  }

  // External Components (stored in externalComponents flattened)
  if (!stop) {
    enumerateExternalComponents(
        origamiFile->externalComponents(), &stop, lambda);
  }

  return foundCapabilities;
}

std::set<CapabilityType> getGraphAllCapabilities(
    const std::vector<uint8_t>& graph) {
  std::set<CapabilityType> availableCapabilities;
  for (const auto& kv : capabilityToPrototypesMap) {
    availableCapabilities.insert(kv.first);
  }
  return getGraphCapabilities(graph, availableCapabilities);
}
} // namespace diamond::engine
