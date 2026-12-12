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

#include <type_traits>

#include <CoreFoundation/CoreFoundation.h>

namespace diamond::cf {
/**
   Use to enable template functions where T should
   be contrained to CF-types.

   CFTypeRef is a psuedo-base class of all CF-types.
   Without true inhertance we can't use std::is_base_of,
   but std::is_convertible is close enough to be useful.
   */
template <class T> using is_cf_type = std::is_convertible<T, CFTypeRef>;

template <class T> using enable_if_cf_type = std::enable_if_t<is_cf_type<T>::value>;

/**
   Enabled only for CF-types.

   Unlike CFRelease(), which is not NULL-safe, this is NULL-safe.

   CFStringRef foo = ...;
   if (_foo != foo) {
     cf::release(foo);
     foo = cf::retain(foo);
   }
   */
template <class T, typename = enable_if_cf_type<T>> void release(T &&t)
{
  if (t) {
    CFRelease(std::forward<T>(t));
  }
}
} // namespace diamond::cf
