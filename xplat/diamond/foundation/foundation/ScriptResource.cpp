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

#include "ScriptResource.h"

namespace diamond::engine {
static std::string scriptFromFile(const std::shared_ptr<ResourceFile>& file) {
  // Make sure that you call ResourceManager::ensureDataInMemoryForResourceFile
  // on file before attempting to create a ScriptResource so we can have the
  // data available.
  assert(file == nullptr || file->data.size());

  if (file) {
    const auto& data = file->data;
    return std::string(data.begin(), data.end());
  } else {
    return "";
  }
}

ScriptResource::ScriptResource(
    const std::string& name,
    const std::shared_ptr<ResourceFile>& file,
    const ScriptFileFormat format)
    : Resource(Type::SCRIPT, name, file),
      format_(format),
      text_(scriptFromFile(file)) {}

const String& ScriptResource::text(void) const {
  return text_;
}

ScriptFileFormat ScriptResource::format(void) const {
  return format_;
};

#pragma mark - Casting

bool resourceIsScript(const std::shared_ptr<const Resource>& resource) {
  return resource ? resource->type() == Type::SCRIPT : false;
}

std::shared_ptr<const ScriptResource> resourceAsScript(
    const std::shared_ptr<const Resource>& resource) {
  return resourceIsScript(resource)
      ? std::static_pointer_cast<const ScriptResource>(resource)
      : nullptr;
}
} // namespace diamond::engine
