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

#include <diamond/foundation/enum_schema_helpers.h>
#include <diamond/foundation/subtypes.h>
#include <diamond/foundation/types.h>
#include <diamond/foundation/unstructured.h>

namespace diamond::engine {
#define __supportTypeGeneric(t, T)  \
  template <>                       \
  struct t<T> {                     \
    static const bool value = true; \
  }
#define __supportTypeSubtype(t, T, S) \
  template <>                         \
  struct t<T, S> {                    \
    static const bool value = true;   \
  }

/**
 * These structs define a set of types/subtypes that are included in the set.
 *
 * All possible types/subtypes should be included in is_any_type and then custom
 * sets are defined for other usage, such as interpolatable types, network
 * types, etc.
 *
 * Examples:
 *
 *  - is_ifv<Type::FLOAT>::value -> true
 *  - is_ifv<Type::IMAGE>::value -> false
 */

template <enum Type T, Subtype S = 0>
struct is_any_type {
  static const bool value = false;
};
__supportTypeGeneric(is_any_type, Type::FLOAT);
__supportTypeSubtype(
    is_any_type,
    Type::FLOAT,
    to_underlying(SubtypeFloat::Percent));
__supportTypeSubtype(
    is_any_type,
    Type::FLOAT,
    to_underlying(SubtypeFloat::Position));
__supportTypeSubtype(
    is_any_type,
    Type::FLOAT,
    to_underlying(SubtypeFloat::Size));
__supportTypeGeneric(is_any_type, Type::VEC2);
__supportTypeSubtype(
    is_any_type,
    Type::VEC2,
    to_underlying(SubtypeFloat::Position));
__supportTypeSubtype(
    is_any_type,
    Type::VEC2,
    to_underlying(SubtypeFloat::Size));
__supportTypeSubtype(
    is_any_type,
    Type::VEC2,
    to_underlying(SubtypeFloat::Anchor));
__supportTypeSubtype(
    is_any_type,
    Type::VEC2,
    to_underlying(SubtypeFloat::MapCenter));
__supportTypeSubtype(
    is_any_type,
    Type::VEC2,
    to_underlying(SubtypeFloat::MapSpan));
__supportTypeGeneric(is_any_type, Type::VEC3);
__supportTypeGeneric(is_any_type, Type::VEC4);
__supportTypeSubtype(
    is_any_type,
    Type::VEC4,
    to_underlying(SubtypeFloat::Edges));
__supportTypeSubtype(
    is_any_type,
    Type::VEC4,
    to_underlying(SubtypeFloat::CornerRadius));
__supportTypeGeneric(is_any_type, Type::BOOLEAN);
__supportTypeSubtype(
    is_any_type,
    Type::BOOLEAN,
    to_underlying(SubtypeBool::Pulse));
__supportTypeGeneric(is_any_type, Type::INTEGER);
__supportTypeGeneric(is_any_type, Type::IMAGE);
__supportTypeGeneric(is_any_type, Type::VIDEO);
__supportTypeGeneric(is_any_type, Type::SOUND);
__supportTypeGeneric(is_any_type, Type::PATH);
__supportTypeGeneric(is_any_type, Type::STRING);
__supportTypeGeneric(is_any_type, Type::UNSTRUCTURED);
__supportTypeSubtype(
    is_any_type,
    Type::UNSTRUCTURED,
    to_underlying(SubtypeUnstructured::LayerID));
__supportTypeSubtype(
    is_any_type,
    Type::UNSTRUCTURED,
    to_underlying(SubtypeUnstructured::Font));
__supportTypeGeneric(is_any_type, Type::DATAFILE);
__supportTypeGeneric(is_any_type, Type::SCRIPT);
__supportTypeGeneric(is_any_type, Type::DIMENSION);
__supportTypeGeneric(is_any_type, Type::DIMENSION_VEC2);
__supportTypeGeneric(is_any_type, Type::SPACING);
__supportTypeGeneric(is_any_type, Type::SPACING_VEC2);
__supportTypeGeneric(is_any_type, Type::TEXT_ATTRIBUTES);
__supportTypeGeneric(is_any_type, Type::KEYFRAMES);
__supportTypeGeneric(is_any_type, Type::PHOTO_LIBRARY_ASSET);
__supportTypeGeneric(is_any_type, Type::SPARK_EFFECT);
__supportTypeGeneric(is_any_type, Type::LAYER_EFFECTS);
__supportTypeGeneric(is_any_type, Type::LOTTIE_ANIMATION);
__supportTypeGeneric(is_any_type, Type::MODEL_3D);
__supportTypeSubtype(
    is_any_type,
    Type::PATCH_INDEX_PATH,
    to_underlying(SubtypePatchIndexPath::Connection));
__supportTypeGeneric(is_any_type, Type::RAW_DATA);
__supportTypeSubtype(
    is_any_type,
    Type::COLOR,
    to_underlying(SubtypeColor::SolidOnly));
__supportTypeGeneric(is_any_type, Type::COLOR);

template <enum Type T, Subtype S = 0>
struct is_vec2_type {
  static const bool value = false;
};
__supportTypeGeneric(is_vec2_type, Type::FLOAT);
__supportTypeGeneric(is_vec2_type, Type::DIMENSION_VEC2);
__supportTypeSubtype(
    is_vec2_type,
    Type::VEC2,
    to_underlying(SubtypeFloat::Position));
// We need this for backwards compatibility - but we won't return a prototype
// for this type + subtype otherwise the editor would show Size as a variance
// twice (for DimensionVec2 and Vec2(Size))
__supportTypeSubtype(
    is_vec2_type,
    Type::VEC2,
    to_underlying(SubtypeFloat::Size));

template <enum Type T, Subtype S = 0>
struct is_vec4_type {
  static const bool value = false;
};
__supportTypeSubtype(
    is_vec4_type,
    Type::VEC4,
    to_underlying(SubtypeFloat::Position));
__supportTypeSubtype(
    is_vec4_type,
    Type::VEC4,
    to_underlying(SubtypeFloat::CornerRadius));
__supportTypeSubtype(
    is_vec4_type,
    Type::VEC4,
    to_underlying(SubtypeFloat::Edges));

template <enum Type T, Subtype S = 0>
struct is_json_compatible {
  static const bool value = false;
};
__supportTypeGeneric(is_json_compatible, Type::FLOAT);
__supportTypeSubtype(
    is_json_compatible,
    Type::FLOAT,
    to_underlying(SubtypeFloat::Percent));
__supportTypeGeneric(is_json_compatible, Type::VEC2);
__supportTypeSubtype(
    is_json_compatible,
    Type::VEC2,
    to_underlying(SubtypeFloat::Position));
__supportTypeSubtype(
    is_json_compatible,
    Type::VEC2,
    to_underlying(SubtypeFloat::Size));
__supportTypeSubtype(
    is_json_compatible,
    Type::VEC2,
    to_underlying(SubtypeFloat::Anchor));
__supportTypeSubtype(
    is_json_compatible,
    Type::VEC2,
    to_underlying(SubtypeFloat::MapCenter));
__supportTypeSubtype(
    is_json_compatible,
    Type::VEC2,
    to_underlying(SubtypeFloat::MapSpan));
__supportTypeGeneric(is_json_compatible, Type::VEC3);
__supportTypeGeneric(is_json_compatible, Type::VEC4);
__supportTypeGeneric(is_json_compatible, Type::BOOLEAN);
__supportTypeGeneric(is_json_compatible, Type::INTEGER);
__supportTypeGeneric(is_json_compatible, Type::STRING);
__supportTypeGeneric(is_json_compatible, Type::UNSTRUCTURED);
__supportTypeSubtype(
    is_json_compatible,
    Type::UNSTRUCTURED,
    to_underlying(SubtypeUnstructured::LayerID));
__supportTypeSubtype(
    is_json_compatible,
    Type::UNSTRUCTURED,
    to_underlying(SubtypeUnstructured::Font));
__supportTypeGeneric(is_json_compatible, Type::DIMENSION);
__supportTypeGeneric(is_json_compatible, Type::DIMENSION_VEC2);
__supportTypeGeneric(is_json_compatible, Type::SPACING);
__supportTypeGeneric(is_json_compatible, Type::SPACING_VEC2);
__supportTypeGeneric(is_json_compatible, Type::PATH);
__supportTypeGeneric(is_json_compatible, Type::TEXT_ATTRIBUTES);
__supportTypeGeneric(is_json_compatible, Type::IMAGE);
__supportTypeGeneric(is_json_compatible, Type::VIDEO);
__supportTypeGeneric(is_json_compatible, Type::SOUND);
__supportTypeGeneric(is_json_compatible, Type::COLOR);

template <enum Type T, Subtype S = 0>
struct is_addable {
  static const bool value = false;
};
__supportTypeGeneric(is_addable, Type::INTEGER);
__supportTypeGeneric(is_addable, Type::FLOAT);
__supportTypeSubtype(
    is_addable,
    Type::FLOAT,
    to_underlying(SubtypeFloat::Percent));
__supportTypeGeneric(is_addable, Type::VEC2);
__supportTypeSubtype(
    is_addable,
    Type::VEC2,
    to_underlying(SubtypeFloat::Position));
__supportTypeSubtype(is_addable, Type::VEC2, to_underlying(SubtypeFloat::Size));
__supportTypeSubtype(
    is_addable,
    Type::VEC2,
    to_underlying(SubtypeFloat::Anchor));
__supportTypeSubtype(
    is_addable,
    Type::VEC2,
    to_underlying(SubtypeFloat::MapCenter));
__supportTypeSubtype(
    is_addable,
    Type::VEC2,
    to_underlying(SubtypeFloat::MapSpan));
__supportTypeGeneric(is_addable, Type::VEC3);
__supportTypeGeneric(is_addable, Type::VEC4);
__supportTypeSubtype(
    is_addable,
    Type::VEC4,
    to_underlying(SubtypeFloat::Position));
__supportTypeSubtype(
    is_addable,
    Type::VEC4,
    to_underlying(SubtypeFloat::Edges));
__supportTypeSubtype(
    is_addable,
    Type::VEC4,
    to_underlying(SubtypeFloat::CornerRadius));
__supportTypeGeneric(is_addable, Type::STRING);
__supportTypeGeneric(is_addable, Type::DIMENSION);
__supportTypeGeneric(is_addable, Type::DIMENSION_VEC2);
__supportTypeGeneric(is_addable, Type::SPACING);
__supportTypeGeneric(is_addable, Type::SPACING_VEC2);
__supportTypeGeneric(is_addable, Type::RAW_DATA);
__supportTypeSubtype(
    is_addable,
    Type::COLOR,
    to_underlying(SubtypeColor::SolidOnly));

template <enum Type T, Subtype S = 0>
struct is_ifb {
  static const bool value = false;
};
__supportTypeGeneric(is_ifb, Type::INTEGER);
__supportTypeGeneric(is_ifb, Type::FLOAT);
__supportTypeGeneric(is_ifb, Type::BOOLEAN);

template <enum Type T, Subtype S = 0>
struct is_ifv {
  static const bool value = false;
};
__supportTypeGeneric(is_ifv, Type::INTEGER);
__supportTypeGeneric(is_ifv, Type::FLOAT);
__supportTypeSubtype(is_ifv, Type::FLOAT, to_underlying(SubtypeFloat::Percent));
__supportTypeGeneric(is_ifv, Type::VEC2);
__supportTypeSubtype(is_ifv, Type::VEC2, to_underlying(SubtypeFloat::Position));
__supportTypeSubtype(is_ifv, Type::VEC2, to_underlying(SubtypeFloat::Size));
__supportTypeSubtype(is_ifv, Type::VEC2, to_underlying(SubtypeFloat::Anchor));
__supportTypeSubtype(
    is_ifv,
    Type::VEC2,
    to_underlying(SubtypeFloat::MapCenter));
__supportTypeSubtype(is_ifv, Type::VEC2, to_underlying(SubtypeFloat::MapSpan));
__supportTypeGeneric(is_ifv, Type::VEC3);
__supportTypeGeneric(is_ifv, Type::VEC4);
__supportTypeSubtype(is_ifv, Type::VEC4, to_underlying(SubtypeFloat::Position));
__supportTypeSubtype(is_ifv, Type::VEC4, to_underlying(SubtypeFloat::Edges));
__supportTypeSubtype(
    is_ifv,
    Type::VEC4,
    to_underlying(SubtypeFloat::CornerRadius));
__supportTypeGeneric(is_ifv, Type::DIMENSION);
__supportTypeGeneric(is_ifv, Type::DIMENSION_VEC2);
__supportTypeGeneric(is_ifv, Type::SPACING);
__supportTypeGeneric(is_ifv, Type::SPACING_VEC2);
__supportTypeSubtype(
    is_ifv,
    Type::COLOR,
    to_underlying(SubtypeColor::SolidOnly));

template <enum Type T, Subtype S = 0>
struct is_network {
  static const bool value = false;
};
__supportTypeGeneric(is_network, Type::UNSTRUCTURED);
__supportTypeGeneric(is_network, Type::IMAGE);
__supportTypeGeneric(is_network, Type::SOUND);
__supportTypeGeneric(is_network, Type::STRING);
__supportTypeGeneric(is_network, Type::VIDEO);
__supportTypeGeneric(is_network, Type::RAW_DATA);
__supportTypeGeneric(is_network, Type::MODEL_3D);

// TODO: When WebSockets supports all Network types, then
// we can replace uses of this with is_network and remove this.
template <enum Type T, Subtype S = 0>
struct is_websocket {
  static const bool value = false;
};
__supportTypeGeneric(is_websocket, Type::UNSTRUCTURED);
__supportTypeGeneric(is_websocket, Type::STRING);
__supportTypeGeneric(is_websocket, Type::RAW_DATA);

template <enum Type T, Subtype S = 0>
struct is_bluetooth {
  static const bool value = false;
};
__supportTypeGeneric(is_bluetooth, Type::STRING);
__supportTypeGeneric(is_bluetooth, Type::RAW_DATA);

/// Whether this patch supports sound.
template <enum Type T, Subtype S = 0>
struct is_sound {
  static const bool value = false;
};
__supportTypeGeneric(is_sound, Type::SOUND);
__supportTypeGeneric(is_sound, Type::RAW_DATA);

// TODO: When the network request patch is ready to download sounds.
// We can remove one of this and have only one.
template <enum Type T, Subtype S = 0>
struct is_base64_encode {
  static const bool value = false;
};
__supportTypeGeneric(is_base64_encode, Type::UNSTRUCTURED);
__supportTypeGeneric(is_base64_encode, Type::IMAGE);
__supportTypeGeneric(is_base64_encode, Type::SOUND);
__supportTypeGeneric(is_base64_encode, Type::STRING);
__supportTypeGeneric(is_base64_encode, Type::RAW_DATA);

// TODO: is_base64_encode differs from is_base64_decode because decode supports
// decoding videos. I think we are a bit cautious in adding video here because
// of the performance concerns. Decode certainly is the most valuable and the
// less risky of the two But at some point we might want to add video support to
// encode and in that case we can unify them again.
template <enum Type T, Subtype S = 0>
struct is_base64_decode {
  static const bool value = false;
};
__supportTypeGeneric(is_base64_decode, Type::UNSTRUCTURED);
__supportTypeGeneric(is_base64_decode, Type::IMAGE);
__supportTypeGeneric(is_base64_decode, Type::SOUND);
__supportTypeGeneric(is_base64_decode, Type::STRING);
__supportTypeGeneric(is_base64_decode, Type::RAW_DATA);
__supportTypeGeneric(is_base64_decode, Type::VIDEO);

template <enum Type T, Subtype S = 0>
struct is_interpolable {
  static const bool value = false;
};
__supportTypeGeneric(is_interpolable, Type::INTEGER);
__supportTypeGeneric(is_interpolable, Type::FLOAT);
__supportTypeSubtype(
    is_interpolable,
    Type::FLOAT,
    to_underlying(SubtypeFloat::Percent));
__supportTypeSubtype(
    is_interpolable,
    Type::FLOAT,
    to_underlying(SubtypeFloat::Position));
__supportTypeSubtype(
    is_interpolable,
    Type::FLOAT,
    to_underlying(SubtypeFloat::Size));
__supportTypeGeneric(is_interpolable, Type::VEC2);
__supportTypeSubtype(
    is_interpolable,
    Type::VEC2,
    to_underlying(SubtypeFloat::Position));
__supportTypeSubtype(
    is_interpolable,
    Type::VEC2,
    to_underlying(SubtypeFloat::Size));
__supportTypeSubtype(
    is_interpolable,
    Type::VEC2,
    to_underlying(SubtypeFloat::Anchor));
__supportTypeSubtype(
    is_interpolable,
    Type::VEC2,
    to_underlying(SubtypeFloat::MapCenter));
__supportTypeSubtype(
    is_interpolable,
    Type::VEC2,
    to_underlying(SubtypeFloat::MapSpan));
__supportTypeGeneric(is_interpolable, Type::VEC3);
__supportTypeGeneric(is_interpolable, Type::VEC4);
__supportTypeSubtype(
    is_interpolable,
    Type::VEC4,
    to_underlying(SubtypeFloat::Position));
__supportTypeSubtype(
    is_interpolable,
    Type::VEC4,
    to_underlying(SubtypeFloat::Edges));
__supportTypeSubtype(
    is_interpolable,
    Type::VEC4,
    to_underlying(SubtypeFloat::CornerRadius));
__supportTypeGeneric(is_interpolable, Type::DIMENSION);
__supportTypeGeneric(is_interpolable, Type::DIMENSION_VEC2);
__supportTypeGeneric(is_interpolable, Type::SPACING);
__supportTypeGeneric(is_interpolable, Type::SPACING_VEC2);
__supportTypeGeneric(is_interpolable, Type::COLOR);

// Not interpolatable types
template <enum Type T, Subtype S = 0>
struct is_non_interpolable {
  static const bool value = false;
};
__supportTypeGeneric(is_non_interpolable, Type::BOOLEAN);
__supportTypeSubtype(
    is_non_interpolable,
    Type::BOOLEAN,
    to_underlying(SubtypeBool::Pulse));
__supportTypeGeneric(is_non_interpolable, Type::INTEGER);
__supportTypeGeneric(is_non_interpolable, Type::IMAGE);
__supportTypeGeneric(is_non_interpolable, Type::VIDEO);
__supportTypeGeneric(is_non_interpolable, Type::SOUND);
__supportTypeGeneric(is_non_interpolable, Type::PATH);
__supportTypeGeneric(is_non_interpolable, Type::STRING);
__supportTypeGeneric(is_non_interpolable, Type::UNSTRUCTURED);
__supportTypeSubtype(
    is_non_interpolable,
    Type::UNSTRUCTURED,
    to_underlying(SubtypeUnstructured::LayerID));
__supportTypeSubtype(
    is_non_interpolable,
    Type::UNSTRUCTURED,
    to_underlying(SubtypeUnstructured::Font));
__supportTypeGeneric(is_non_interpolable, Type::DATAFILE);
__supportTypeGeneric(is_non_interpolable, Type::SCRIPT);
__supportTypeGeneric(is_non_interpolable, Type::TEXT_ATTRIBUTES);
__supportTypeGeneric(is_non_interpolable, Type::KEYFRAMES);
__supportTypeGeneric(is_non_interpolable, Type::PHOTO_LIBRARY_ASSET);
__supportTypeGeneric(is_non_interpolable, Type::SPARK_EFFECT);
__supportTypeGeneric(is_non_interpolable, Type::LAYER_EFFECTS);
__supportTypeGeneric(is_non_interpolable, Type::LOTTIE_ANIMATION);
__supportTypeGeneric(is_non_interpolable, Type::MODEL_3D);

template <enum Type T, Subtype S = 0>
struct is_float {
  static const bool value = false;
};
__supportTypeGeneric(is_float, Type::FLOAT);
__supportTypeSubtype(
    is_float,
    Type::FLOAT,
    to_underlying(SubtypeFloat::Percent));
__supportTypeSubtype(
    is_float,
    Type::FLOAT,
    to_underlying(SubtypeFloat::Position));
__supportTypeSubtype(is_float, Type::FLOAT, to_underlying(SubtypeFloat::Size));
__supportTypeGeneric(is_float, Type::VEC2);
__supportTypeSubtype(
    is_float,
    Type::VEC2,
    to_underlying(SubtypeFloat::Position));
__supportTypeSubtype(is_float, Type::VEC2, to_underlying(SubtypeFloat::Size));
__supportTypeSubtype(is_float, Type::VEC2, to_underlying(SubtypeFloat::Anchor));
__supportTypeSubtype(
    is_float,
    Type::VEC2,
    to_underlying(SubtypeFloat::MapCenter));
__supportTypeSubtype(
    is_float,
    Type::VEC2,
    to_underlying(SubtypeFloat::MapSpan));
__supportTypeGeneric(is_float, Type::VEC3);
__supportTypeGeneric(is_float, Type::VEC4);
__supportTypeSubtype(
    is_float,
    Type::VEC4,
    to_underlying(SubtypeFloat::Position));
__supportTypeSubtype(
    is_float,
    Type::VEC4,
    to_underlying(SubtypeFloat::CornerRadius));
__supportTypeSubtype(is_float, Type::VEC4, to_underlying(SubtypeFloat::Edges));
__supportTypeGeneric(is_float, Type::DIMENSION);
__supportTypeGeneric(is_float, Type::DIMENSION_VEC2);
__supportTypeGeneric(is_float, Type::SPACING);
__supportTypeGeneric(is_float, Type::SPACING_VEC2);
__supportTypeGeneric(is_float, Type::COLOR);

template <enum Type T, Subtype S = 0>
struct is_b {
  static const bool value = false;
};
__supportTypeGeneric(is_b, Type::BOOLEAN);
} // namespace diamond::engine
