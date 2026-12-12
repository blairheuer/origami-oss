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

#include <map>

#include "../composition/composition.h"

namespace diamond::engine {
class ResourceManager;

/**
 * A serializer dumps a graph into a map for formats like JSON.
 */
class IDeserializer {
 public:
  /**
   * Returns a map of component names to serialized representations.
   */
  virtual bool deserialize(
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
      std::string& errorRecoveryURL) const = 0;

  virtual ~IDeserializer() {}
};
} // namespace diamond::engine
