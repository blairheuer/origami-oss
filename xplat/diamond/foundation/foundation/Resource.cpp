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

#include "Resource.h"

#include <memory>

#include <diamond/foundation/types.h>

namespace diamond::engine {
Resource::Resource(
    const Type type,
    std::string name,
    std::shared_ptr<ResourceFile> file)
    : name_(std::move(name)), type_(type), file_(std::move(file)) {}

Resource::Resource(
    const Type type,
    std::string name,
    std::shared_ptr<ResourceFile> file,
    std::shared_ptr<ResourceFile> bookmark)
    : name_(std::move(name)),
      type_(type),
      file_(std::move(file)),
      bookmark_(std::move(bookmark)) {}

Resource::Resource(
    const Type type,
    std::string name,
    std::shared_ptr<ResourceFile> file,
    std::shared_ptr<ResourceFile> bookmark,
    std::shared_ptr<ResourceFile> preview)
    : name_(std::move(name)),
      type_(type),
      file_(std::move(file)),
      bookmark_(std::move(bookmark)),
      preview_(std::move(preview)) {}

const std::string& Resource::name(void) const {
  return name_;
}

Type Resource::type(void) const {
  return type_;
}

#pragma mark - ResourceFile

const std::shared_ptr<ResourceFile>& Resource::file(void) const {
  return file_;
}

const std::shared_ptr<ResourceFile>& Resource::bookmark(void) const {
  return bookmark_;
}

const std::shared_ptr<ResourceFile>& Resource::preview(void) const {
  return preview_;
}
} // namespace diamond::engine
