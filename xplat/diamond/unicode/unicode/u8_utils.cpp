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

#include "u8_utils.h"
#include <unicode/utf8.h>

namespace diamond::unicode {
// Check if a buffer is valid UTF-8.
// Uses public ICU API U8_NEXT to iterate through code points.
bool isUTF8(const char* s, const size_t n) {
  if (!n) {
    return true; // empty files are UTF-8 encoded
  }

  int32_t i = 0;
  int32_t length = static_cast<int32_t>(n);

  while (i < length) {
    UChar32 c;
    U8_NEXT(s, i, length, c);

    // U8_NEXT returns a negative value for invalid UTF-8 sequences
    if (c < 0) {
      return false;
    }

    // Check if it's a valid Unicode character
    if (!U_IS_UNICODE_CHAR(c)) {
      return false;
    }
  }

  return true;
}

bool isUTF8(const std::string& s) {
  return isUTF8(s.c_str(), s.size());
}
} // namespace diamond::unicode
