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

#include "text_segmentation.h"

#include <diamond/utils/vector.h>

#include "grapheme_utils.h"
#include "u32_utils.h"

namespace diamond::unicode::segmentation {
void enumerate_graphemes(
    const std::u32string& string,
    const std::function<void(const std::u32string&)>& lambda) {
  long index = 0;
  const long length = string.length();
  while (index < length) {
    const long brk = nextBreak(string, index);
    const std::u32string grapheme = string.substr(index, brk - index);
    lambda(grapheme);
    index = brk;
  }
}

long count(const std::u32string& string) {
  long count = 0;
  enumerate_graphemes(string, [&count](const std::u32string&) { count++; });

  return count;
}

long count(const std::string& string) {
  const auto str = toU32String(string);
  return count(str);
}

std::vector<std::u32string> split(const std::u32string& string) {
  std::vector<std::u32string> vec;
  enumerate_graphemes(string, [&vec](const std::u32string& grapheme) {
    vec.push_back(grapheme);
  });

  return vec;
}

std::vector<std::string> split(const std::string& string) {
  std::vector<std::string> vec;
  enumerate_graphemes(
      toU32String(string), [&vec](const std::u32string& grapheme) {
        vec.push_back(fromU32String(grapheme));
      });

  return vec;
}

template <typename T>
static T _substring(const T& string, const long position, const long length) {
  const auto vector = split(string);
  const auto pieces = vector::slice(vector, position, position + length);
  T s;
  std::for_each(
      pieces.begin(), pieces.end(), [&s](const T& piece) { s += piece; });
  return s;
}

std::string
substring(const std::string& string, const long position, const long length) {
  return _substring(string, position, length);
}

std::u32string substring(
    const std::u32string& string,
    const long position,
    const long length) {
  return _substring(string, position, length);
}
} // namespace diamond::unicode::segmentation
