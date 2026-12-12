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

#include "DataFileResource.h"

#include <diamond/foundation/unstructured_parser.h>
#include <diamond/utils/string.h>

namespace diamond::engine {
#pragma mark - Parsing

static Unstructured parseDataFile(
    const std::shared_ptr<ResourceFile>& file,
    DataFileFormat format) {
  // Make sure that you call ResourceManager::ensureDataInMemoryForResourceFile
  // on file before attempting to create a DataFileResource so we can have the
  // data available.
  assert(file == nullptr || file->data.size());

  if (format == DataFileFormat::JSON && !file->data.empty()) {
    std::optional<Unstructured> parsed =
        parseJSONToUnstructured(string::from_vector(file->data));
    if (parsed.has_value()) {
      return *parsed;
    }
  }
  return Unstructured::empty();
}

#pragma mark - Class

DataFileResource::DataFileResource(
    const std::string& name,
    const std::shared_ptr<ResourceFile>& file,
    const std::shared_ptr<ResourceFile>& bookmark,
    const DataFileFormat format)
    : Resource(Type::DATAFILE, name, file, bookmark),
      format_(format),
      parsed_(parseDataFile(file, format)) {}

const Unstructured& DataFileResource::parsed() const {
  return parsed_;
}

DataFileFormat DataFileResource::format() const {
  return format_;
};

#pragma mark - Casting

bool resourceIsDataFile(const std::shared_ptr<const Resource>& resource) {
  return resource ? resource->type() == Type::DATAFILE : false;
}

std::shared_ptr<const DataFileResource> resourceAsDataFile(
    const std::shared_ptr<const Resource>& resource) {
  return resourceIsDataFile(resource)
      ? std::static_pointer_cast<const DataFileResource>(resource)
      : nullptr;
}
} // namespace diamond::engine
