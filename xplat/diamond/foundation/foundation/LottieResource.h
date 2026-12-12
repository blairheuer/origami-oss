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

namespace diamond::engine {
class LottieResource final : public Resource {
 public:
  LottieResource(
      const std::string& name,
      const std::shared_ptr<ResourceFile>& file,
      const std::shared_ptr<ResourceFile>& bookmark,
      const std::shared_ptr<ResourceFile>& preview,
      LottieFileFormat format,
      const Float duration,
      const Float width,
      const Float height);

  // Convenience constructor to initialize a Lottie Animation from the JSON
  // data.
  LottieResource(const std::string& name, const Value::UnstructuredRefOrCopy u);

  LottieFileFormat format(void) const;
  Float duration(void) const;
  Float width(void) const;
  Float height(void) const;

 private:
  LottieFileFormat format_;
  Float duration_;
  Float width_;
  Float height_;
};

#pragma mark - Casting

bool resourceIsLottieFile(const std::shared_ptr<const Resource>& resource);
std::shared_ptr<const LottieResource> resourceAsLottie(
    const std::shared_ptr<const Resource>& resource);
} // namespace diamond::engine
