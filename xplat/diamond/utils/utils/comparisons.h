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

#include <initializer_list>
#include <type_traits>

namespace diamond::comparisons {
template <class T>
#ifdef __OBJC__
constexpr bool is_objc_object = std::is_convertible<T, id>::value;
#else
constexpr bool is_objc_object = false;
#endif

// NOTE: This defines isEqual() functions for various types, calling whatever is
// most appropriate to compare two values of that type.

template <
    class T,
    typename = std::enable_if_t<
        !std::is_floating_point<T>::value && !is_objc_object<T>>>
bool isEqual(const T& t, const T& u) {
  return t == u;
}

template <class T, typename = std::enable_if_t<is_objc_object<T>>>
bool isEqual(T t, T u) {
  return t == u;
}

bool isEqual(float f1, float f2);

bool isEqual(double d1, double d2);

/// Returns true if any of value is equal to any of the list initializer
/// example: isEqualToAnyOf(x, {1,2,3}) and will return true if x is either 1, 2
/// or 3.
template <typename T>
static bool isEqualToAnyOf(const T& value, std::initializer_list<T> args) {
  for (const auto& i : args) {
    if (i == value) {
      return true;
    }
  }
  return false;
}
} // namespace diamond::comparisons
