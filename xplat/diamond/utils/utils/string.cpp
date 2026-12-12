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

// @lint-ignore CLANGTIDY
#include "string.h"

#include <algorithm>
#include <cctype>
#include <unordered_map>

namespace diamond::string {
bool starts_with(
    const std::string& str,
    const std::string& search,
    const long position) {
  return !search.empty() && str.size() >= (search.size() + position) &&
      str.substr(position, search.size()) == search;
}

bool ends_with(const std::string& str, const std::string& search) {
  return !search.empty() && str.size() >= search.size() &&
      str.substr(str.size() - search.size()) == search;
}

std::vector<std::string> split_with_token(
    const std::string& str,
    const std::string& token) {
  if (token.empty()) {
    return {str};
  }

  std::vector<std::string> list;

  for (size_t start = 0, end; start < str.length();
       start = end + token.length()) {
    size_t position = str.find(token, start);
    end = position != std::string::npos ? position : str.length();
    list.push_back(str.substr(start, end - start));
  }

  if (ends_with(str, token) || str.empty()) {
    list.emplace_back("");
  }

  return list;
}

std::vector<uint8_t> to_vector(const std::string& str) {
  std::vector<uint8_t> vec(str.begin(), str.end());
  return vec;
}

std::string from_vector(const std::vector<uint8_t>& vec) {
  std::string str(vec.begin(), vec.end());
  return str;
}

static inline void _ltrim(
    std::string::const_iterator& beginIt,
    std::string::const_iterator& endIt) {
  while (beginIt != endIt && std::isspace(*beginIt)) {
    ++beginIt;
  }
}

static inline void _rtrim(
    std::string::const_iterator& beginIt,
    std::string::const_iterator& endIt) {
  if (endIt == beginIt) {
    return;
  }
  do {
    --endIt;
  } while (endIt != beginIt && std::isspace(*endIt));
  ++endIt;
}

std::string ltrim(const std::string& str) {
  auto beginIt = str.cbegin();
  auto endIt = str.cend();
  _ltrim(beginIt, endIt);
  return {beginIt, endIt};
}

std::string rtrim(const std::string& str) {
  auto beginIt = str.cbegin();
  auto endIt = str.cend();
  _rtrim(beginIt, endIt);
  return {beginIt, endIt};
}

std::string trim(const std::string& str) {
  auto beginIt = str.cbegin();
  auto endIt = str.cend();
  _ltrim(beginIt, endIt);
  _rtrim(beginIt, endIt);
  return {beginIt, endIt};
}

std::string double_escape(const std::string& str) {
  const std::unordered_map<char, char> sequences = {
      {'\a', 'a'},
      {'\b', 'b'},
      {'\f', 'f'},
      {'\n', 'n'},
      {'\r', 'r'},
      {'\t', 't'},
      {'\v', 'v'},
  };

  std::string r;
  for (const char& c : str) {
    auto seq = sequences.find(c);
    if (seq != sequences.end()) {
      r += "\\";
      r += seq->second;
    } else {
      r += c;
    }
  }
  return r;
}

std::string escape_double_quotes(const std::string& str) {
  std::string r;
  for (const char& c : str) {
    if (c == '"') {
      r += "\\\"";
    } else {
      r += c;
    }
  }
  return r;
}

std::string file_extension(const std::string& fileName) {
  const size_t index = fileName.rfind('.', fileName.length());
  if (index != std::string::npos) {
    const std::string extension =
        fileName.substr(index + 1, fileName.length() - 1);
    return extension;
  }
  return "";
}

std::optional<uint64_t> stringToIdentifier(const std::string& string) noexcept {
  if (!string.empty()) {
    try {
      const uint64_t identifier =
          static_cast<unsigned long long>(std::stoull(string));
      return identifier;
    } catch (const std::exception&) {
      return std::nullopt;
    }
  }

  return std::nullopt;
}

std::string remove_whitespaces(const std::string& s) {
  std::string str = s;
  str.erase(
      std::remove_if(
          str.begin(), str.end(), [](char c) { return std::isspace(c); }),
      str.end());
  return str;
}

std::string replace(const std::string& s, char oldChar, char newChar) {
  std::string str = s;
  std::transform(
      str.begin(), str.end(), str.begin(), [oldChar, newChar](char c) {
        return c == oldChar ? newChar : c;
      });
  return str;
}

bool contains(const std::string& str, const std::string& search) {
  return !search.empty() && str.find(search) != std::string::npos;
}

bool contains_case_insensitive(
    const std::string& str,
    const std::string& search) {
  if (search.empty()) {
    return false;
  }

  std::string str_lower = str;
  std::string search_lower = search;

  std::transform(
      str_lower.begin(), str_lower.end(), str_lower.begin(), [](char c) {
        return std::tolower(c);
      });
  std::transform(
      search_lower.begin(),
      search_lower.end(),
      search_lower.begin(),
      [](char c) { return std::tolower(c); });

  return str_lower.find(search_lower) != std::string::npos;
}

} // namespace diamond::string
