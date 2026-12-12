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

#include <diamond/foundation/defs.h>
#include <diamond/foundation/types.h>

namespace diamond::engine {
// A common struct for storing the ID and Type of a resource.
struct ResourceReference {
  Type type = Type::IMAGE;
  ID identifier = IDInvalid;

  bool operator==(const ResourceReference& other) const;
  bool operator!=(const ResourceReference& other) const;
  bool operator<(const ResourceReference& other) const;
};
} // namespace diamond::engine

namespace std {
template <>
struct hash<diamond::engine::ResourceReference> {
  size_t operator()(const diamond::engine::ResourceReference& r) const;
};
} // namespace std
