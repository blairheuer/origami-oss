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

#include <folly/container/small_vector.h>

namespace diamond::engine {
/// Use this class whenever you have a vector based on loops. This uses
/// folly::small_vector which stores N elements inline before allocating
/// space on the heap. Because most loops are of size 1, we fix this N
/// to 1 so that most loops can be handled inline for performance.
template <class Value>
using LoopBasedVector = folly::small_vector<Value, 1>;
} // namespace diamond::engine
