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

#include <diamond/foundation/Loop.h>
#include <diamond/foundation/value.h>

namespace diamond::engine {
struct TypeInfo;

/// Returns the value at the given loop index, using modulo when loop index
/// outside loop count.
const Value& valueAtLoopIndex(const Loop& s, const LoopIndex loopIndex);

/// Returns the value at the given loop index, using modulo when loop index
/// outside loop count, and casting to the given type info (and additionally
/// first to the given source type info).
const Value& valueAtLoopIndexCasting(
    const Loop& loop,
    const LoopIndex loopIndex,
    const TypeInfo& typeInfo,
    const TypeInfo* sourceTypeInfo = nullptr);

// Adjusts negative loop indices so that they work to start from end of loop
// count.
LoopIndex sanitizeUserProvidedLoopIndex(
    const Loop& loop,
    const Integer userProvidedLoopIndex);

// Easy ways to print a loop like "{value, value, value, }"
std::ostream& operator<<(std::ostream& os, const Loop& loop);

/// Converts a value to a loop for given port identifier.
Loop convertValueToLoop(const Value& value, const PortID portID);

/// Converts a map of values to a map of loops.
DLoopMap convertValueMapToLoopMap(const DValueMap& valueMap);

/// Returns a new loop that starts with the value at `index` and can be iterated
/// over the next `forUseWithLoopCount` elements. If needed the function will
/// use elements from another iteration of the loop. To clarify, some examples:
/// loopRange([a, b, c, d, e], 1, 2) = [b, c]
/// loopRange([a, b, c, d, e], 3, 4) = [d, e, a, b]
/// loopRange([a, b, c, d, e], 3, 9) = [d, e, a, b, c]
/// loopRange([a, b], 1, 4) = [b, a]
/// loopRange([a, b, c, d, e], 6, 2) = [b, c]
Loop loopRange(
    const Loop& loop,
    const LoopIndex index,
    const LoopCount forUseWithLoopCount);
} // namespace diamond::engine
