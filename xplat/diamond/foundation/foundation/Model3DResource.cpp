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

#include "Model3DResource.h"

#include <algorithm>
#include <cctype>

#include <diamond/utils/string.h>

namespace diamond::engine {
Model3DResource::Model3DResource(
    const std::string& name,
    const std::shared_ptr<ResourceFile>& file,
    const std::shared_ptr<ResourceFile>& bookmark,
    Model3DFileFormat format)
    : Resource(Type::MODEL_3D, name, file, bookmark), format_(format) {}

Model3DResource::Model3DResource(
    const std::string& name,
    const unsigned char* dataPtr,
    const SizeType dataSize,
    Model3DFileFormat format)
    : Resource(
          Type::MODEL_3D,
          name,
          ResourceFile::fromData(dataPtr, dataSize, name)),
      format_(format) {}

Model3DFileFormat Model3DResource::format(void) const {
  return format_;
}

Model3DFileFormat model3DFileFormatForFileName(const std::string& fileName) {
  std::string extension = string::file_extension(fileName);
  std::transform(
      extension.begin(),
      extension.end(),
      extension.begin(),
      [](unsigned char c) { return static_cast<char>(std::tolower(c)); });
  if (extension == "dae") {
    return Model3DFileFormat::DAE;
  }
  if (extension == "usdz") {
    return Model3DFileFormat::USDZ;
  }
  return Model3DFileFormat::INVALID;
}

#pragma mark - Casting

bool resourceIsModel3DFile(const std::shared_ptr<const Resource>& resource) {
  return resource ? resource->type() == Type::MODEL_3D : false;
}

std::shared_ptr<const Model3DResource> resourceAsModel3D(
    const std::shared_ptr<const Resource>& resource) {
  return resourceIsModel3DFile(resource)
      ? std::static_pointer_cast<const Model3DResource>(resource)
      : nullptr;
}
} // namespace diamond::engine
