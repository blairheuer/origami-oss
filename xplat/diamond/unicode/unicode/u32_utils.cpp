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

#include "u32_utils.h"

#include <codecvt>
#include <locale>

namespace diamond::unicode {
using U8ToU32Converter =
    std::wstring_convert<std::codecvt_utf8<char32_t>, char32_t>;

std::u32string toU32String(const std::string& s) {
  U8ToU32Converter conv;
  return conv.from_bytes(s);
}

std::string fromU32String(const std::u32string& s) {
  U8ToU32Converter conv;
  return conv.to_bytes(s);
}
} // namespace diamond::unicode
