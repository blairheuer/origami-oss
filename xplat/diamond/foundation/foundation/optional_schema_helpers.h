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

#include <optional>

#include <diamond/foundation/optionals_generated.h>

// Optionals for Vector values can be automatically managed with the attribute
// std_optional on the fbs definition. However for Scalar types, first you must
// create the flatbuffer definition, ideally on optionals.fbs The convention is
// to have two fields a boolean field called hasValue, and the actual value
// named value. There is no code generation for this kind of optionals, so you
// must implement the pack/unpack methods for your table For pack you just need
// to create the flatbuffer with values when std::optional has any value For
// unpack just check that your defined value 'hasValue' is true to convert the
// flatbuffer value into a std::optional For more info please visit the

namespace diamond::engine {
inline dflatbuffers::Offset<OptionalFloat> pack(
    dflatbuffers::FlatBufferBuilder& builder,
    const std::optional<Float>& object) {
  if (object.has_value()) {
    return CreateOptionalFloat(builder, true, *(object));
  }
  return 0;
}

inline std::optional<Float> unpack(const OptionalFloat* object) {
  if (object && object->hasValue()) {
    return std::optional<Float>(object->value());
  }
  return std::nullopt;
}

inline dflatbuffers::Offset<OptionalTextDecorator> pack(
    dflatbuffers::FlatBufferBuilder& builder,
    const std::optional<TextDecoratorStyle>& object) {
  if (object.has_value()) {
    return CreateOptionalTextDecorator(builder, true, *(object));
  }
  return 0;
}

inline std::optional<TextDecoratorStyle> unpack(
    const OptionalTextDecorator* object) {
  if (object && object->hasValue()) {
    return std::optional<TextDecoratorStyle>(object->value());
  }
  return std::nullopt;
}

inline dflatbuffers::Offset<OptionalTextTransform> pack(
    dflatbuffers::FlatBufferBuilder& builder,
    const std::optional<TextTransformType>& object) {
  if (object.has_value()) {
    return CreateOptionalTextTransform(builder, true, *(object));
  }
  return 0;
}

inline std::optional<TextTransformType> unpack(
    const OptionalTextTransform* object) {
  if (object && object->hasValue()) {
    return std::optional<TextTransformType>(object->value());
  }
  return std::nullopt;
}
} // namespace diamond::engine
