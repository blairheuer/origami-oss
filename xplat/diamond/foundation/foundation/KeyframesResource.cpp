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

#include "KeyframesResource.h"

namespace diamond::engine {
KeyframesResource::KeyframesResource(
    const std::string& name,
    const std::shared_ptr<ResourceFile>& file,
    const std::shared_ptr<ResourceFile>& bookmark,
    const KeyframesFileFormat format,
    const Float duration,
    const Float width,
    const Float height)
    : Resource(Type::KEYFRAMES, name, file, bookmark),
      format_(format),
      duration_(duration),
      width_(width),
      height_(height) {}

KeyframesFileFormat KeyframesResource::format(void) const {
  return format_;
}

Float KeyframesResource::duration(void) const {
  return duration_;
}

Float KeyframesResource::width(void) const {
  return width_;
}

Float KeyframesResource::height(void) const {
  return height_;
}

#pragma mark - Casting

bool resourceIsKeyframes(const std::shared_ptr<const Resource> resource) {
  return resource ? resource->type() == Type::KEYFRAMES : false;
}

std::shared_ptr<const KeyframesResource> resourceAsKeyframes(
    const std::shared_ptr<const Resource> resource) {
  return resourceIsKeyframes(resource)
      ? std::static_pointer_cast<const KeyframesResource>(resource)
      : nullptr;
}
} // namespace diamond::engine
