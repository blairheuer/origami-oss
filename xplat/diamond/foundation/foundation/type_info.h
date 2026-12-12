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

#include <iosfwd>
#include <memory>
#include <optional>
#include <utility>

#include <diamond/foundation/subtypes.h>
#include <diamond/foundation/types.h>
#include <diamond/foundation/value.h>

namespace diamond::engine {
struct TypeInfoF;

struct TypeInfo {
  Type type = Type::FLOAT;
  Subtype subtype = SubtypeGeneric;
  std::optional<Value> minimumValue = std::nullopt;
  std::optional<Value> maximumValue = std::nullopt;
  std::optional<Value> autoSentinelValue = std::nullopt;
  std::vector<uint8_t> dependencyVector = {};

  // Since minimum, maximum, and auto-sentinel are all values, we have strongly
  // typed wrappers that make sure you do not skip one when inserting another.
  struct OptionalValueWrapper {
    explicit OptionalValueWrapper(std::optional<Value> value = std::nullopt)
        : value(std::move(value)) {};
    std::optional<Value> value = std::nullopt;
  };
  struct MinimumValue final : public OptionalValueWrapper {
    using OptionalValueWrapper::OptionalValueWrapper;
  };
  struct MaximumValue final : public OptionalValueWrapper {
    using OptionalValueWrapper::OptionalValueWrapper;
  };
  struct AutoSentinelValue final : public OptionalValueWrapper {
    using OptionalValueWrapper::OptionalValueWrapper;
  };

  TypeInfo(
      const Type type = Type::FLOAT,
      const Subtype subtype = SubtypeGeneric,
      const MinimumValue minimumValue = MinimumValue(),
      const MaximumValue maximumValue = MaximumValue(),
      const AutoSentinelValue autoSentinelValue = AutoSentinelValue(),
      std::vector<uint8_t> dependencyVec = std::vector<uint8_t>());

  // Handles specific subtypes being cast to_underying to get Subtype.
  template <typename SpecificSubtype>
  TypeInfo(
      const Type type,
      const SpecificSubtype specificSubtype,
      const MinimumValue minimumValue = MinimumValue(),
      const MaximumValue maximumValue = MaximumValue(),
      const AutoSentinelValue autoSentinelValue = AutoSentinelValue(),
      std::vector<uint8_t> dependencyVec = std::vector<uint8_t>())
      : TypeInfo(
            type,
            to_underlying(specificSubtype),
            std::move(minimumValue),
            std::move(maximumValue),
            std::move(autoSentinelValue),
            std::move(dependencyVec)) {}

  TypeInfo(const TypeInfo&) = default;
  TypeInfo& operator=(const TypeInfo&) = default;
  TypeInfo(TypeInfo&&) = default;
  TypeInfo& operator=(TypeInfo&&) = default;

  bool operator==(const TypeInfo& other) const;
  bool operator!=(const TypeInfo& other) const;
};

/// An empty type info that can be returned anywhere you need to return a const
/// reference.
const TypeInfo& nullTypeInfo(void);

/// Whether the castValueToType() would cast the value to something else.
bool shouldCastValueToType(const Value& value, const TypeInfo& typeInfo);

/// Applies any casting to enforce the type on the value, if necessary.
/// Call shouldCastValueToType() first if you need to check if this will do
/// anything.
const Value& castValueToType(const Value& value, const TypeInfo& typeInfo);

std::ostream& operator<<(std::ostream& os, const TypeInfo& typeInfo);

std::string portNameForTypeInfo(const TypeInfo& typeInfo, const bool looped);

/// Returns the value with any vector dependencies from the type info resolved.
Value resolveVectorDependency(const Value& val, const TypeInfo& typeInfo);
} // namespace diamond::engine
