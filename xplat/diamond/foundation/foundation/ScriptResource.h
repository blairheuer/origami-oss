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
class ScriptResource final : public Resource {
 public:
  ScriptResource(
      const std::string& name,
      const std::shared_ptr<ResourceFile>& file,
      const ScriptFileFormat format);

  const String& text(void) const;
  ScriptFileFormat format(void) const;

 private:
  const ScriptFileFormat format_;
  const String text_;
};

#pragma mark - Casting

bool resourceIsScript(const std::shared_ptr<const Resource>& resource);
std::shared_ptr<const ScriptResource> resourceAsScript(
    const std::shared_ptr<const Resource>& resource);
} // namespace diamond::engine
