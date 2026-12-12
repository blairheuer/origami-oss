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

#include <vector>

#include <algorithm>
#include <optional>

/// This file provides a set of utilities to work with std::vector
/// Most of the methods here are inspired by Array of JS
namespace diamond::vector {
/// Returns the first index at which a given element can be found in the vector,
/// or -1 if it is not present.
template <typename T>
static long indexOf(const std::vector<T>& collection, const T& value) {
  auto result = std::find(std::begin(collection), std::end(collection), value);
  if (result != std::end(collection)) {
    return std::distance(collection.begin(), result);
  }
  return -1;
}

/// Returns the last index at which a given element can be found in the vector,
/// or -1 if it is not present. The vector is searched backwards.
template <typename T>
static long lastIndexOf(const std::vector<T>& collection, const T& value) {
  auto result =
      std::find(std::rbegin(collection), std::rend(collection), value);
  if (result != std::rend(collection)) {
    return std::distance(result, collection.rend()) - 1;
  }
  return -1;
}

/// Returns true when all elements in the vector are the same as 'value'
/// This method has a peculiarity: When the collection is empty it returns true.
/// which btw is the same behavior in JS:
/// console.log([].every(function(c){return c == 'hello'}));
template <typename T>
static bool allEquals(const std::vector<T>& collection, const T& value) {
  return std::all_of(collection.begin(), collection.end(), [value](T v) {
    return v == value;
  });
}

/// Returns a copy of a portion of a vector into a new vector object from start
/// to end (end not included) where start and end represent the index of items
/// in that vector. The original vector will not be modified. Parameters *start*
/// Zero-based index at which to start extraction. A negative index can be used,
/// indicating an offset from the end of the sequence. slice(-2) extracts the
/// last two elements in the sequence. If start is not provided. slice starts
/// from the index 0. If start is greater than the index range of the sequence,
/// an empty array is returned.
///
/// *end* [Optional]
/// Zero-based index before which to end extraction. slice extracts up to but
/// not including end. For example, slice(1,4) extracts the second element
/// through the fourth element (elements indexed 1, 2, and 3). A negative index
/// can be used, indicating an offset from the end of the sequence. slice(2,-1)
/// extracts the third element through the second-to-last element in the
/// sequence. If end is omitted, slice extracts through the end of the sequence.
/// If end is greater than the length of the sequence, slice extracts through to
/// the end of the sequence.
template <typename T>
static std::vector<T> slice(
    const std::vector<T>& vector,
    const long start = 0,
    const std::optional<long> optionalEnd = std::nullopt) {
  long end = vector.size();
  if (optionalEnd.has_value()) {
    end = *optionalEnd;
  }

  long _start = start;

  if (start < 0) {
    _start = vector.size() + start;
  }

  if (end < 0) {
    end = vector.size() + end;
  }

  if (_start > vector.size()) {
    return {};
  }

  if (end > vector.size()) {
    end = vector.size();
  }

  if (_start > end) {
    return {};
  }

  return {vector.begin() + _start, vector.begin() + end};
}
} // namespace diamond::vector
