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

#include <map>
#include <vector>

#include <diamond/foundation/resource_file.h>
#include <diamond/foundation/value.h>

namespace diamond::engine {
class Resource {
 protected:
  Resource(
      const Type type,
      std::string name,
      std::shared_ptr<ResourceFile> file);

  Resource(
      const Type type,
      std::string name,
      std::shared_ptr<ResourceFile> file,
      std::shared_ptr<ResourceFile> bookmark);

  Resource(
      const Type type,
      std::string name,
      std::shared_ptr<ResourceFile> file,
      std::shared_ptr<ResourceFile> bookmark,
      std::shared_ptr<ResourceFile> preview);

 public:
  virtual ~Resource() = default;

  const std::string& name(void) const;
  Type type(void) const;

#pragma mark - ResourceFile

  const std::shared_ptr<ResourceFile>& file(void) const;
  const std::shared_ptr<ResourceFile>& bookmark(void) const;
  const std::shared_ptr<ResourceFile>& preview(void) const;

 private:
  const std::string name_;
  const Type type_;

  const std::shared_ptr<ResourceFile> file_;
  const std::shared_ptr<ResourceFile> bookmark_;
  const std::shared_ptr<ResourceFile> preview_;
};
} // namespace diamond::engine
