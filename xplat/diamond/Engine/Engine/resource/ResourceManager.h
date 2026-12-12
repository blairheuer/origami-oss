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

#include <vector>

#include <EngineConfig/EngineConfig.h>
#include <diamond/foundation/Resource.h>
#include <diamond/foundation/value.h>
#include <folly/container/F14Map.h>
#include "../core/IPatchEvaluationContextResourceManager.h"
#include "../util/iterator_indirect.h"

namespace diamond::engine {
class ResourceManager final : public IPatchEvaluationContextResourceManager {
 public:
  explicit ResourceManager(std::shared_ptr<const EngineConfig> config);

  void addResource(const ID opaque, std::shared_ptr<const Resource> resource);
  void removeResource(const ID opaque);

  /// Returns the resource if it exists or a null shared_ptr.
  const std::shared_ptr<const Resource>& getResource(const ID opaque) const;

  /// Returns the javascript for the given script resource identifier.
  /// Returns empty string if not present or not a script file.
  /// Sets outError if provided and there was an error.
  const std::string& getJavascriptScript(const ID opaque, std::string* outError)
      const;

  bool hasValidCacheDirectory() const;
  void copyFileToCache(
      const std::string& filePath,
      const std::string& cacheFileName) const;
  UInteger resourceFileSize(const std::shared_ptr<ResourceFile>& file) const;

  bool ensureDataInCacheForResourceFile(
      const std::shared_ptr<ResourceFile>& file) const;
  bool ensureDataInMemoryForResourceFile(
      const std::shared_ptr<ResourceFile>& file) const;

  std::string cachedFilePathForFile(
      const std::shared_ptr<ResourceFile>& file) const;

  using ResourceMap = folly::F14FastMap<ID, std::shared_ptr<const Resource>>;
  using ResourceIterable = IteratorIndirection<ResourceMap>;

  ResourceIterable resources(void) const;
  ResourceMap::const_iterator begin(void) const;
  ResourceMap::const_iterator end(void) const;

  std::string uniqueResourceName(const std::string& fileName) const;

#pragma mark - IPatchEvaluationContextResourceManager

  std::string urlCacheDirectory(void) const override;
  bool resourceExistsForID(const ID resourceID) const override;
  const std::string& fileNameForResourceID(const ID opaque) const override;
  const std::vector<uint8_t>& dataForResourceID(const ID opaque) const override;

 private:
  std::shared_ptr<const EngineConfig> config_;
  ResourceMap resources_;

  bool resourceExistsWithName(const std::string& fileName) const;
  bool fileNamesAreEqual(const std::string& a, const std::string& b) const;
  std::ifstream fileStreamForFile(std::shared_ptr<ResourceFile> file) const;
};
} // namespace diamond::engine
