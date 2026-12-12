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

#include <vector>

namespace diamond::string {
/// Determines whether a string begins with the characters of a specified
/// search, returning true or false as appropriate.
/// @param search: The characters to be searched for at the start of str.
/// @param position: The position in this str at which to begin searching for
/// 'search'. Optional.
bool starts_with(
    const std::string& str,
    const std::string& search,
    const long position = 0);

/// Determines whether a string ends with the characters of a specified search,
/// returning true or false as appropriate.
/// @param search: The characters to be searched for at the end of str.
bool ends_with(const std::string& str, const std::string& search);

/// Returns an vector containing substrings from the str that have been divided
/// by a given token.
std::vector<std::string> split_with_token(
    const std::string& str,
    const std::string& token);

/// Returns a vector out of the string.
std::vector<uint8_t> to_vector(const std::string& str);

/// Returns a string from a vector.
std::string from_vector(const std::vector<uint8_t>& vec);

/// Returns a string that removes all leading whitespaces from the original
/// string.
std::string ltrim(const std::string& str);

/// Returns a string that removes all trailing whitespaces from the original
/// string.
std::string rtrim(const std::string& str);

/// Returns a string that removes both leading and trailing whitespaces from the
/// original string.
std::string trim(const std::string& str);

/// Returns a string with double backlash escaping characters
/// for example: "\r" would be converted to "\\r"
std::string double_escape(const std::string& str);

/// Returns a string with quotes escaped. Use when you need to wrap a string
/// in quotes and have to make sure that there are no quotes inside.
std::string escape_double_quotes(const std::string& str);

/// Returns the file extension. For example: if fileName = "image.png" it
/// returns "png". returns an empty string if the file name doesn't contain an
/// extension.
std::string file_extension(const std::string& fileName);

/// Returns a valid patch identifier or null if the string couldn't be parsed
std::optional<uint64_t> stringToIdentifier(const std::string& string) noexcept;

/// Returns a string with all whitespaces (space, tab, etc) removed
[[nodiscard]] std::string remove_whitespaces(const std::string& str);

/// Returns a string where all occurences of oldChar are changed with newChar.
/// - Parameters:
///   - str: original string.
///   - oldChar: the character to replace.
///   - newChar: the new character.
[[nodiscard]] std::string
replace(const std::string& str, char oldChar, char newChar);

/// Determines whether a string contains the specified search string,
/// returning true or false as appropriate.
/// @param str: The string to search within.
/// @param search: The substring to search for.
bool contains(const std::string& str, const std::string& search);

/// Determines whether a string contains the specified search string
/// (case-insensitive), returning true or false as appropriate.
/// @param str: The string to search within.
/// @param search: The substring to search for (case-insensitive comparison).
bool contains_case_insensitive(
    const std::string& str,
    const std::string& search);

} // namespace diamond::string
