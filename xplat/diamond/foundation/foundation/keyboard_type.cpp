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

#include "keyboard_type.h"

#include <diamond/foundation/types.h>

namespace diamond::engine {
const std::vector<String>& keyboardTypes() {
  static std::vector<String> names{
      "Default",
      "ASCII Only",
      "Numbers and Punctuation",
      "URL",
      "Number Pad",
      "Phone Pad",
      "Name or Phone",
      "Email Address",
      "Decimal Pad",
      "Twitter",
      "Web Search",
      "ASCII Numbers",
  };
  return names;
}

const std::vector<String>& keyboardThemes() {
  static std::vector<String> names{
      "Default",
      "Light",
      "Dark",
  };
  return names;
}
} // namespace diamond::engine
