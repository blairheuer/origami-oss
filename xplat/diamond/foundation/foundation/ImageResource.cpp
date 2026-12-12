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

#include "ImageResource.h"

namespace diamond::engine {
ImageResource::ImageResource(
    const std::string& name,
    const std::shared_ptr<ResourceFile>& file,
    const std::shared_ptr<ResourceFile>& bookmark,
    const ImageFormat format,
    const Float width,
    const Float height,
    const Float scale)
    : Resource(Type::IMAGE, name, file, bookmark),
      format_(format),
      width_(width),
      height_(height),
      scale_(scale) {}

ImageResource::ImageResource(
    const std::string& name,
    const unsigned char* dataPtr,
    const SizeType dataSize,
    const Float width,
    const Float height,
    const ImageFormat format)
    : Resource(
          Type::IMAGE,
          name,
          ResourceFile::fromData(dataPtr, dataSize, name)),
      format_(format),
      width_(width),
      height_(height),
      scale_(1) // Network images always assume 1x for now
{}

ImageResource::ImageResource(
    const std::string& name,
    const std::string& data,
    const Float width,
    const Float height,
    const ImageFormat format)
    : Resource(Type::IMAGE, name, ResourceFile::fromString(data, name)),
      format_(format),
      width_(width),
      height_(height),
      scale_(1) // Network images always assume 1x for now
{}

ImageFormat ImageResource::format(void) const {
  return format_;
};

Float ImageResource::width(void) const {
  return width_;
};

Float ImageResource::height(void) const {
  return height_;
};

Float ImageResource::scale(void) const {
  return scale_;
};

#pragma mark - Casting

bool resourceIsImage(const std::shared_ptr<const Resource>& resource) {
  return resource ? resource->type() == Type::IMAGE : false;
}

std::shared_ptr<const ImageResource> resourceAsImage(
    const std::shared_ptr<const Resource>& resource) {
  return resourceIsImage(resource)
      ? std::static_pointer_cast<const ImageResource>(resource)
      : nullptr;
}
} // namespace diamond::engine
