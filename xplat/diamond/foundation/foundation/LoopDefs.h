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

#include <cstddef>
#include <cstdint>

namespace diamond::engine {
using LoopIndex = size_t;

using LoopCount =
    size_t; // Same as LoopIndex but allows us to be a bit clearer.

static const LoopCount LoopMaxCount = 1000;

static const LoopIndex LoopNotFound = SIZE_MAX;

/// Used to indicate whether a loop index is not meant to apply to a specific
/// loop index. This is used when reading a static layer in a component that
/// should apply to all loops of that layer.
static const LoopIndex LoopIndexAny = SIZE_MAX;
} // namespace diamond::engine
