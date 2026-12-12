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

#include <diamond/foundation/Resource.h>
#include <diamond/foundation/resource_file.h>
#include <diamond/foundation/types.h>

namespace diamond::engine {
class KeyframesResource final : public Resource {
 public:
  KeyframesResource(
      const std::string& name,
      const std::shared_ptr<ResourceFile>& file,
      const std::shared_ptr<ResourceFile>& bookmark,
      const KeyframesFileFormat format,
      const Float duration,
      const Float width,
      const Float height);

  KeyframesFileFormat format(void) const;
  Float duration(void) const;
  Float width(void) const;
  Float height(void) const;

 private:
  const KeyframesFileFormat format_;
  const Float duration_;
  const Float width_;
  const Float height_;
};

#pragma mark - Casting

bool resourceIsKeyframes(const std::shared_ptr<const Resource> resource);
std::shared_ptr<const KeyframesResource> resourceAsKeyframes(
    const std::shared_ptr<const Resource> resource);
} // namespace diamond::engine
