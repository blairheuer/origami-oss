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

#include <memory>

#include <diamond/foundation/types.h>

namespace diamond::engine {
struct ResourceFile;

/// Interface for PatchEvaluationContext to ResourceManager
class IPatchEvaluationContextResourceManager {
 public:
  /// Returns the directory in which to store the URL cache for resources
  /// related to this resource manager.
  virtual std::string urlCacheDirectory(void) const = 0;

  /// Returns whether a resource exists for the given identifier.
  virtual bool resourceExistsForID(const ID resourceID) const = 0;

  /// Returns the file name for the resource.
  virtual const std::string& fileNameForResourceID(const ID opaque) const = 0;

  /// Returns the data for the resource. Will load from disk if not already
  /// loaded.
  virtual const std::vector<uint8_t>& dataForResourceID(
      const ID opaque) const = 0;

  virtual ~IPatchEvaluationContextResourceManager() {}
};
} // namespace diamond::engine
