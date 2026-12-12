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

#include "dconversion.h"

namespace diamond::engine::conversion {
Float stringToFloat(const std::string& s) {
  return diamond::engine::stringToFloat(s, true, nullptr);
}

Integer stringToInteger(const std::string& s) {
  return floatToInteger(stringToFloat(s));
}

Integer floatToInteger(const Float f) {
  const Float accuracy = f > 1000.0 ? 0.0001 : 0.00001;
  return static_cast<int64_t>(round(f / accuracy) * accuracy);
}
} // namespace diamond::engine::conversion
