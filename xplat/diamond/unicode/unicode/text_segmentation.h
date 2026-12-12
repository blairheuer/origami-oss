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

#include <functional>
#include <string>
#include <vector>

/// Set of utilities that use UAX 29 https://unicode.org/reports/tr29/
/// to correctly perform unicode text segmentation taking into account grapheme
/// clusters.
namespace diamond::unicode::segmentation {
/// iterates through each individual grapheme cluster in the string.
void enumerate_graphemes(
    const std::u32string& string,
    const std::function<void(const std::u32string&)>& lambda);

/// Return the number of grapheme clusters in the string.
long count(const std::u32string& string);

/// Return the number of grapheme clusters in the string.
long count(const std::string& string);

/// Return a vector of grapheme clusters one per element.
std::vector<std::u32string> split(const std::u32string& string);

/// Return a vector of grapheme clusters one per element.
std::vector<std::string> split(const std::string& string);

/// Return the substring of the text using grapheme clusters.
std::string
substring(const std::string& string, const long position, const long length);

/// Return the substring of the text using grapheme clusters.
std::u32string
substring(const std::u32string& string, const long position, const long length);
} // namespace diamond::unicode::segmentation
