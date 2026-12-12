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

#include <diamond/uuid/uuid.h>

#include <string>

namespace diamond::engine {

/// Base class for holding a UUID. You must derive from this to get a typed
/// UUID so if you have multiple to keep track of, you do not mix them up.
/// There is a derived UUID class below if you just need a simple one.
template <class T>
class UUIDBase {
 public:
  UUIDBase() = default;
  explicit UUIDBase(std::string uuid) : uuid_(std::move(uuid)) {}
  UUIDBase(const UUIDBase& other) = default; // copy constructor
  UUIDBase(UUIDBase&& other) noexcept = default; // move constructor
  UUIDBase& operator=(const UUIDBase& other) = default; // copy assignment
  UUIDBase& operator=(UUIDBase&& other) noexcept = default; // move assignment
  virtual ~UUIDBase() = default;

  /// Returns a new UUID with a newly generated UUID.
  static T generate(void) {
    return T(diamond::uuid::generate());
  }

  /// Returns a new UUID with an empty UUID value.
  static T empty(void) {
    return T("");
  }

  /// Will return the underlying UUID when converted to string.
  operator const std::string&(void) const {
    return uuid_;
  }

  /// Returns whether the UUID is empty.
  bool isEmpty(void) const {
    return uuid_.empty();
  }

  auto operator<=>(const UUIDBase&) const = default;

 protected:
  /// UUID that we allow subclasses to access directly.
  std::string uuid_;
};

/// Basic derived class to use as UUID. You should prefer to make your own
/// subclass so you can do type checking on arguments to make sure you are
/// getting what you expect.
class UUID final : public UUIDBase<UUID> {
 public:
  explicit UUID(std::string uuid) : UUIDBase(std::move(uuid)) {}
};

} // namespace diamond::engine

namespace std {
template <>
struct hash<diamond::engine::UUID> {
  size_t operator()(const diamond::engine::UUID& uuid) const;
};
} // namespace std
