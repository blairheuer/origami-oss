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

#include "VideoResource.h"

namespace diamond::engine {
VideoResource::VideoResource(
    const std::string& name,
    const std::shared_ptr<ResourceFile>& file,
    const std::shared_ptr<ResourceFile>& bookmark,
    const std::shared_ptr<ResourceFile>& preview,
    const MediaContainer container,
    const Float duration,
    const Float width,
    const Float height)
    : Resource(Type::VIDEO, name, file, bookmark, preview),
      container_(container),
      duration_(duration),
      width_(width),
      height_(height) {}

VideoResource::VideoResource(const std::string& name, const std::string& data)
    : Resource(Type::VIDEO, name, ResourceFile::fromString(data, name)),
      // For now we just assume the container as MP4, 1s as the duration, and
      // 1x1 dimensions.
      container_(MediaContainer::MP4),
      duration_(1),
      width_(1),
      height_(1) {}

VideoResource::VideoResource(
    const std::string& name,
    const unsigned char* dataPtr,
    const SizeType dataSize)
    : Resource(
          Type::VIDEO,
          name,
          ResourceFile::fromData(dataPtr, dataSize, name)),
      // For now we just assume the container as MP4, 1s as the duration, and
      // 1x1 dimensions.
      container_(MediaContainer::MP4),
      duration_(1),
      width_(1),
      height_(1) {}

MediaContainer VideoResource::container(void) const {
  return container_;
};

Float VideoResource::duration(void) const {
  return duration_;
}

Float VideoResource::width(void) const {
  return width_;
};

Float VideoResource::height(void) const {
  return height_;
};

#pragma mark - Casting

bool resourceIsVideo(const std::shared_ptr<const Resource>& resource) {
  return resource ? resource->type() == Type::VIDEO : false;
}

std::shared_ptr<const VideoResource> resourceAsVideo(
    const std::shared_ptr<const Resource>& resource) {
  return resourceIsVideo(resource)
      ? std::static_pointer_cast<const VideoResource>(resource)
      : nullptr;
}
} // namespace diamond::engine
