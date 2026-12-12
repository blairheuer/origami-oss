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

#include <string>

#include <diamond/foundation/types.h>

namespace diamond::engine::conversion {
// Converts a string to a float.
Float stringToFloat(const std::string& s);

// Convenience that wraps floatToInteger(stringToFloat(s)).
Integer stringToInteger(const std::string& s);

// We need to round up values that are really close to the next integer.
// For example: 0.99999 should be 1 and not 0.
// This used to use string conversion for the rounding, which would round at
// one less decimal place if the number was over 1000, so keeping that logic
// here for now to avoid this breaking anything.
Integer floatToInteger(const Float f);
} // namespace diamond::engine::conversion
