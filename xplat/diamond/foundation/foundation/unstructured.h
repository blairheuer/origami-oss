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
#include <string>
#include <vector>

#include <boost/variant/variant.hpp>
#include <diamond/foundation/ResourceReference.h>
#include <diamond/foundation/UnstructuredType_generated.h>
#include <diamond/foundation/types.h>

namespace diamond::engine {
struct Unstructured;
struct Value;

struct Unstructured {
  using Type = UnstructuredType;

  using Map = std::map<std::string, Unstructured>;
  using Array = std::vector<Unstructured>;
  using Resource = ResourceReference;

  static const Map& emptyMap();
  static const Array& emptyArray();
  static const Resource& nullResource();

  Unstructured();
  Unstructured(const Unstructured& other) = default;
  Unstructured(const Map& map);
  Unstructured(Map&& map);
  Unstructured(const Array& array);
  Unstructured(Array&& array);
  Unstructured(const std::string& s);
  Unstructured(std::string&& s);
  Unstructured(const Resource& rr);
  Unstructured(const char* s);
  Unstructured(const Bool b);
  Unstructured(const Integer i);
  Unstructured(const ID i);
  Unstructured(const Float f);
  Unstructured(const FloatVec2& fv);
  Unstructured(const FloatVec3& fv);
  Unstructured(const FloatVec4& fv);
  Unstructured(const GradientColor& gc);
  explicit Unstructured(const Value& f);

  static const Unstructured& empty();

  Unstructured& operator=(Unstructured& other) = default;
  Unstructured& operator=(const Unstructured& other) = default;

  bool operator==(const Unstructured& other) const;
  bool operator!=(const Unstructured& other) const;
  bool operator>(const Unstructured& other) const;
  bool operator>=(const Unstructured& other) const;
  bool operator<(const Unstructured& other) const;
  bool operator<=(const Unstructured& other) const;

  Type type() const;
  const Map& asMap() const;
  const Array& asArray() const;
  Integer asInteger() const;
  Bool asBool() const;
  ID asId() const;
  Float asFloat() const;
  std::string asString() const;
  const Resource& asResource() const;
  operator FloatVec2() const;
  operator FloatVec3() const;
  operator FloatVec4() const;
  operator Dimension() const;
  operator DimensionVec2() const;
  operator Spacing() const;
  operator SpacingVec2() const;

  /// A user-facing string representation. Can use within a prototype.
  std::string asPrettyString(void) const;

  /// A developer-facing string representation. Do not expose in the prototype.
  std::string asDebugString(void) const;

  /// Representation used to make sure that control characters are kept as
  /// control characters and not interpretted.
  std::string asStringWithDoubleEscape(void) const;

  /// Internal helper to have asString be able to act differently when recursive
  /// to quote strings. Needs to be public to be called by AsStringVisitor.
  std::string asStringRecursive(const bool doubleEscape) const;

  /// Call to get the hash for this Unstructured.
  size_t hash(void) const;

 private:
  boost::variant<
      std::nullptr_t,
      Map,
      Array,
      Float,
      Integer,
      ID,
      std::string,
      Resource,
      Bool>
      repr;
};
} // namespace diamond::engine

namespace std {
template <>
struct hash<diamond::engine::Unstructured> {
  size_t operator()(const diamond::engine::Unstructured& unstructured) const;
};
} // namespace std
