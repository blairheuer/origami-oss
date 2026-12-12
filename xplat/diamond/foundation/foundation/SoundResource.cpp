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

#include "SoundResource.h"

namespace diamond::engine {
SoundResource::SoundResource(
    const std::string& name,
    const std::shared_ptr<ResourceFile>& file,
    const std::shared_ptr<ResourceFile>& bookmark,
    const MediaContainer container,
    const Float duration)
    : Resource(Type::SOUND, name, file, bookmark),
      container_(container),
      duration_(duration) {}

SoundResource::SoundResource(const std::string& name, const std::string& data)
    : Resource(Type::SOUND, name, ResourceFile::fromString(data, name)),
      container_(MediaContainer::WAV), // For now we just assume the container
                                       // as wav and 1s as the duration.
      duration_(1.0) {}

SoundResource::SoundResource(
    const std::string& name,
    const unsigned char* dataPtr,
    const SizeType dataSize)
    : Resource(
          Type::SOUND,
          name,
          ResourceFile::fromData(dataPtr, dataSize, name)),
      container_(MediaContainer::WAV), // For now we just assume the container
                                       // as wav and 1s as the duration.
      duration_(1.0) {}

MediaContainer SoundResource::container(void) const {
  return container_;
};

Float SoundResource::duration(void) const {
  return duration_;
}

#pragma mark - Casting

bool resourceIsSound(const std::shared_ptr<const Resource>& resource) {
  return resource ? resource->type() == Type::SOUND : false;
}

std::shared_ptr<const SoundResource> resourceAsSound(
    const std::shared_ptr<const Resource>& resource) {
  return resourceIsSound(resource)
      ? std::static_pointer_cast<const SoundResource>(resource)
      : nullptr;
}
} // namespace diamond::engine
