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

#include <optional>

#include <diamond/foundation/graph.h>
#include "../resource/ResourceManager.h"
#include "deserializer.h"
#include "serializer.h"

namespace diamond::engine {
// Returns the source path for the given resource/resource type from the
// serialized map.
std::optional<std::string> resourceSourcePath(
    const ResourceInfo& resourceInfo,
    const ResourceFileType fileType,
    const folly::F14FastMap<std::string, std::vector<uint8_t>>& serialized);

/// Returns the file name to use on the system to store in the cache.
std::string cacheFileNameForType(
    const ResourceInfo& resourceInfo,
    const ResourceFileType fileType);

ResourceInfo resourceInfoForResource(
    const ID opaque,
    const std::shared_ptr<const Resource>& resource,
    const bool includeFilenames = true);

/**
 * A (de)serializer that converts between a composition and a Flatbuffer.
 */
class FlatbuffersSerializer final : public IDeserializer, public ISerializer {
 public:
  folly::F14FastMap<std::string, std::vector<uint8_t>> serialize(
      const std::shared_ptr<Composition>& composition,
      const std::shared_ptr<ResourceManager>& resourceManager) const;

  bool deserialize(
      const folly::F14FastMap<std::string, std::vector<uint8_t>>& serialized,
      const std::shared_ptr<ResourceManager>& resourceManager,
      CompositionPtr& result,
      DValueMap& rootValues,
      folly::F14FastMap<ID, ResourceInfo>& rootResources,
      uint32_t& readFileVersion,
      uint32_t& readFileCompatibilityVersion,
      ErrorCode& errCode,
      std::string& errorDescription,
      std::string& errorTitle,
      std::string& errorRecoveryURL) const;

  std::vector<uint8_t> serialize(
      const Patch& object,
      std::vector<dflatbuffers::Offset<IDValue>>* flatValues = nullptr,
      const DValueMap& mapVal = {}) const;

  bool deserialize(const std::vector<uint8_t>& serialized, Patch& result) const;
};
} // namespace diamond::engine
