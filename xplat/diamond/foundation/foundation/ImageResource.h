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

#include <diamond/foundation/Resource.h>
#include <diamond/foundation/types.h>

namespace diamond::engine {
class ImageResource final : public Resource {
 public:
  ImageResource(
      const std::string& name,
      const std::shared_ptr<ResourceFile>& file,
      const std::shared_ptr<ResourceFile>& bookmark,
      const ImageFormat format,
      const Float width,
      const Float height,
      const Float scale);

  // Convenience constructor to initialize an Image from the raw data from a
  // Network Request.
  ImageResource(
      const std::string& name,
      const unsigned char* dataPtr,
      const SizeType dataSize,
      const Float width,
      const Float height,
      const ImageFormat format);

  // Convenience constructor to initialize an Image from the raw data from a
  // Network Request, CPP only.
  ImageResource(
      const std::string& name,
      const std::string& data,
      const Float width,
      const Float height,
      const ImageFormat format);

  ImageFormat format(void) const;
  Float width(void) const;
  Float height(void) const;
  Float scale(void) const;

 private:
  const ImageFormat format_;
  const Float width_;
  const Float height_;
  const Float scale_;
};

#pragma mark - Casting

bool resourceIsImage(const std::shared_ptr<const Resource>& resource);
std::shared_ptr<const ImageResource> resourceAsImage(
    const std::shared_ptr<const Resource>& resource);
} // namespace diamond::engine
