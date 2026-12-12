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

#include <diamond/foundation/types.h>
#include <diamond/foundation/types_generated.h>

namespace diamond::engine {
inline FloatVec2F pack(
    dflatbuffers::FlatBufferBuilder& builder,
    const diamond::engine::FloatVec2& object) {
  (void)builder;
  return FloatVec2F(object.x, object.y);
}

inline FloatVec2 unpack(const FloatVec2F* object) {
  return FloatVec2{object->x(), object->y()};
}

inline FloatVec3F pack(
    dflatbuffers::FlatBufferBuilder& builder,
    const diamond::engine::FloatVec3& object) {
  (void)builder;
  return FloatVec3F(object.x, object.y, object.z);
}

inline FloatVec3 unpack(const FloatVec3F* object) {
  return FloatVec3{object->x(), object->y(), object->z()};
}

inline FloatVec4F pack(
    dflatbuffers::FlatBufferBuilder& builder,
    const diamond::engine::FloatVec4& object) {
  (void)builder;
  return FloatVec4F(object.x, object.y, object.z, object.w);
}

inline FloatVec4 unpack(const FloatVec4F* object) {
  return FloatVec4{object->x(), object->y(), object->z(), object->w()};
}
} // namespace diamond::engine
