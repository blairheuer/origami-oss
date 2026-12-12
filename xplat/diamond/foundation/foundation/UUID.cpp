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

#include "UUID.h"

#include <diamond/utils/hash.h>

size_t std::hash<diamond::engine::UUID>::operator()(
    const diamond::engine::UUID& uuid) const {
  size_t seed = 0;
  diamond::hash_combine(seed, static_cast<const std::string&>(uuid));
  return seed;
}
