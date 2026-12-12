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

#include <diamond/core/map.h>
#include <diamond/foundation/array.h>
#include <folly/container/F14Set.h>

#include "dflatbuffers/flatbuffers.h"

namespace dflatbuffers {

// Based on what is used to implement diamond::map, we have to
// call different methods to pack it, so these provide indirection
// to call the right method.
#if DIAMOND_MAP_USE_FASTMAP
template <typename T, typename Alloc = std::allocator<T>>
Offset<Vector<T>> DiamondMapCreateVector(
    FlatBufferBuilder& fbb,
    std::vector<T, Alloc>* v) {
  return fbb.CreateVector(*v);
}
#else
template <typename T, typename Alloc = std::allocator<T>>
Offset<Vector<Offset<T>>> DiamondMapCreateVector(
    FlatBufferBuilder& fbb,
    std::vector<Offset<T>, Alloc>* v) {
  return fbb.CreateVectorOfSortedTables(v);
}
#endif

/// Use to easily convert from a raw type to the enum, ensuring value is in
/// range. Useful for taking user input and mapping it to an enum.
template <typename T, typename S = unsigned long>
T valueToEnum(const S value, const T defaultIfOutOfRange = T::MIN) {
  const T result = static_cast<T>(value);
  if (dflatbuffers::IsOutRange(result, T::MIN, T::MAX)) {
    return defaultIfOutOfRange;
  }
  return result;
}

inline Offset<Vector<Offset<String>>> CreateVectorOfStrings(
    dflatbuffers::FlatBufferBuilder& builder,
    const std::vector<std::string>& v) {
  std::vector<Offset<String>> offsets(v.size());
  for (size_t i = 0; i < v.size(); i++) {
    offsets[i] = builder.CreateString(v[i]);
  }
  return builder.CreateVector(offsets);
}

inline Offset<Vector<Offset<String>>> CreateVectorOfStrings(
    dflatbuffers::FlatBufferBuilder& builder,
    const diamond::engine::Array<std::string>& v) {
  std::vector<Offset<String>> offsets(v.size());
  for (size_t i = 0; i < v.size(); i++) {
    offsets[i] = builder.CreateString(v[i]);
  }
  return builder.CreateVector(offsets);
}

inline Offset<Vector<Offset<String>>> CreateVectorOfStrings(
    dflatbuffers::FlatBufferBuilder& builder,
    const std::set<std::string>& v) {
  std::vector<Offset<String>> offsets(v.size());
  std::transform(
      v.begin(),
      v.end(),
      std::back_inserter(offsets),
      [&builder](const std::string& value) {
        return builder.CreateString(value);
      });
  return builder.CreateVector(offsets);
}

inline Offset<Vector<Offset<String>>> CreateVectorOfStrings(
    dflatbuffers::FlatBufferBuilder& builder,
    const folly::F14FastSet<std::string>& v) {
  std::vector<Offset<String>> offsets(v.size());
  std::transform(
      v.begin(),
      v.end(),
      std::back_inserter(offsets),
      [&builder](const std::string& value) {
        return builder.CreateString(value);
      });
  return builder.CreateVector(offsets);
}
} // namespace dflatbuffers
