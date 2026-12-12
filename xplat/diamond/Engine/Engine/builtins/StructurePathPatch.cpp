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

#include "StructurePathPatch.h"

#include <diamond/utils/string.h>

#include <algorithm>
#include <iostream>
#include <sstream>
#include <string>

namespace diamond::engine {
/// Determine if the string represents a positive integer.
static bool isPositiveInteger(const std::string& s) {
  return !s.empty() && std::all_of(s.begin(), s.end(), [](unsigned char c) {
    return std::isdigit(c);
  });
}

/// Determine if the string is surrounded by quotes.
static bool isQuoted(const std::string& s) {
  static const std::string quote = "\"";
  return diamond::string::starts_with(s, quote) &&
      diamond::string::ends_with(s, quote);
}

// Traverses the whole Tree Recursively, adding all matching keys to the passed
// in Array
static void recursiveSearch(
    const std::string& needle,
    const Unstructured& haystack,
    Unstructured::Array& resultsArray) {
  if (haystack.type() == Unstructured::Type::MAP) {
    for (const auto& kv : haystack.asMap()) {
      recursiveSearch(needle, kv.second, resultsArray);
      if (kv.first == needle) {
        resultsArray.push_back(kv.second);
      }
    }
  } else if (haystack.type() == Unstructured::Type::ARRAY) {
    for (const auto& val : haystack.asArray()) {
      recursiveSearch(needle, val, resultsArray);
    }
  }
}

// Splits a JSONPath string into it's components.
static std::vector<std::string> getTokensFromPath(const std::string& s) {
  bool noMerge = true;
  char delim = '.';
  std::stringstream ss(s);
  std::string item;
  std::string merge;
  std::vector<std::string> tokens;
  while (std::getline(ss, item, delim)) {
    if (item[0] == '"' && item[item.size() - 1] != '"' && noMerge) {
      // Start merging tokens.
      // We're using "" to escape a . or a number in the Token
      noMerge = false;
      merge = item;
      continue;
    }
    if (noMerge) {
      tokens.push_back(std::move(item));
    } else {
      merge += "." + item;
      if (item[item.size() - 1] == '"') {
        // Here we end the token merge.
        noMerge = true;
        tokens.push_back(std::move(merge));
      }
    }
  }
  return tokens;
}

// Helper function to filter an object with a given token/key it also takes into
// account any previous operators (wildcard and recursive descent).
static Unstructured getObjectFromToken(
    const std::string& token,
    const Unstructured& jsonObj,
    const bool& wildcard,
    const bool& recursiveDescent) {
  if (wildcard) {
    // We always return an Array when the search is a wildcard
    Unstructured::Array newArr;

    // This is used to process each element, whether the element is in an Array
    // or Map
    const auto processElement = [&newArr, token](const Unstructured& element) {
      if (element.type() == Unstructured::Type::MAP) {
        const auto& elementMap = element.asMap();
        const auto& iter = elementMap.find(token);
        if (iter != elementMap.end()) {
          newArr.push_back(iter->second);
        }
      }
    };

    if (jsonObj.type() == Unstructured::Type::MAP) {
      // For a wildcard we treat the Map as an Array (ignore the keys)
      // and return it as an array
      for (const auto& it : jsonObj.asMap()) {
        processElement(it.second);
      }
    } else if (jsonObj.type() == Unstructured::Type::ARRAY) {
      for (const auto& element : jsonObj.asArray()) {
        processElement(element);
      }
    }
    return newArr;
  } else if (recursiveDescent) {
    // Search recursively on the JSON looking for matching keys and always
    // return it as an array.
    Unstructured::Array arr;
    recursiveSearch(token, jsonObj, arr);
    return arr;
  } else {
    if (jsonObj.type() == Unstructured::Type::MAP) {
      const auto& jsonMap = jsonObj.asMap();
      const auto& iter = jsonMap.find(token);
      if (iter != jsonMap.end()) {
        return iter->second;
      }
    }
  }
  return Unstructured::empty();
}

// Helper function to select an object from a specific index, taking the
// wildcard into consideration There cannot be recursive descent for Indexes, it
// only works for keys
static Unstructured getObjectFromIndex(
    const int& index,
    const Unstructured& jsonObj,
    const bool& wildcard) {
  if (wildcard) {
    // Wildcard always return an array
    if (jsonObj.type() == Unstructured::Type::ARRAY) {
      Unstructured::Array newArr;
      for (const auto& element : jsonObj.asArray()) {
        if (element.type() == Unstructured::Type::ARRAY) {
          const auto& elemArr = element.asArray();
          if (elemArr.size() > index) {
            newArr.push_back(elemArr[index]);
          }
        }
      }
      return newArr;
    }
  } else {
    if (jsonObj.type() == Unstructured::Type::ARRAY) {
      const auto& jsonArr = jsonObj.asArray();
      if (jsonArr.size() > index) {
        return jsonArr[index];
      }
    }
  }
  return Unstructured::empty();
}

// Takes an Unstructured Map/Array and filters it according to the path
void StructurePathPatch::filterInPlace(
    Unstructured& jsonObject,
    const std::string& path) const {
  std::vector<std::string> tokens = getTokensFromPath(path);
  bool wildcard = false;
  bool recursiveDescent = false;
  for (const auto& token : tokens) {
    if (isPositiveInteger(token)) {
      // The Token is a positive integer. Which Indicates we're looking for an
      // Index inside an Array
      int index = atoi(token.c_str());
      jsonObject = getObjectFromIndex(index, jsonObject, wildcard);
      wildcard = recursiveDescent = false;
    } else if (isQuoted(token)) {
      // If the token is quoted we just treated as a Key even if it's a number
      // just strip the ""
      std::string unquoted = token.substr(1, token.size() - 2);
      jsonObject =
          getObjectFromToken(unquoted, jsonObject, wildcard, recursiveDescent);
      wildcard = recursiveDescent = false;
    } else if (token.empty()) {
      // If token is empty then we're using the recursive search operator ..
      recursiveDescent = true;
      // Restore the wildcard value in case it was true.
      wildcard = false;
    } else if ("*" == token) {
      wildcard = true;
      // Restore the recursiveDescent value in case it was true.
      recursiveDescent = false;
    } else {
      // This is just a key element in the JSON
      jsonObject =
          getObjectFromToken(token, jsonObject, wildcard, recursiveDescent);
      wildcard = recursiveDescent = false;
    }
  }
}
} // namespace diamond::engine
