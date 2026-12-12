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
#include <string>

#include <diamond/core/range.h>

namespace diamond::unicode {
/// Returns the same string with all the characters capitalized.
std::string uppercase(const std::string& str);

/// Returns the same string with all the characters lower cased.
std::string lowercase(const std::string& str);

/// Returns the string with the first character of each word capitalized.
std::string capitalize(const std::string& str);

/// Finds and returns the range of the first occurrence of a given substring
/// within the string callers can specify the starting point of the search and
/// whether they need the search be case sensitive or not. it returns a valid
/// range or nullopt if the substring doesn't exist within the string.
/// - Parameters:
/// - string: The content string.
/// - substr: The substring to find.
/// - pos: The starting point of the search default is 0 so it can be left
/// unspecified.
/// - caseSensitive: default is true.
std::optional<Range> range_of_string(
    const std::string& string,
    const std::string& substr,
    unsigned long pos = 0,
    const bool caseSensitive = true);
std::optional<Range> range_of_string(
    const std::u32string& string,
    const std::u32string& substr,
    unsigned long pos = 0,
    const bool caseSensitive = true);

/// Returns a new string in which all occurrences of the 'find' string in 'text'
/// are replaced by 'replace' string. callers can specify if the 'find'
/// parameter needs to be case sensitive or not
std::string text_replace(
    const std::string& text,
    const std::string& find,
    const std::string& replace,
    const bool caseSensitive);
} // namespace diamond::unicode
