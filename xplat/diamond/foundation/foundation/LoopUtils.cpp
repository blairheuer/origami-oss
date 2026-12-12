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

#include "LoopUtils.h"

#include <diamond/foundation/type_info.h>
#include <diamond/utils/dflags.h>
#include <folly/container/F14Map.h>

namespace diamond::engine {
const Value& valueAtLoopIndex(const Loop& loop, const LoopIndex loopIndex) {
  const size_t loopSize = loop.size();
  if (loopSize) {
    return loop.at(loopIndex % loopSize);
  }
  return nullValue();
}

const Value& valueAtLoopIndexCasting(
    const Loop& loop,
    const LoopIndex loopIndex,
    const TypeInfo& typeInfo,
    const TypeInfo* sourceTypeInfo) {
  // If the loop is empty, return the default for the type info, to avoid
  // returning the null value.
  if (loop.empty()) {
    return Value::defaultValue(typeInfo.type);
  }

  // Find the value to cast in the loop.
  const Value& value = valueAtLoopIndex(loop, loopIndex);

  // Cast to the source port type first, then the current port type info.
  if (sourceTypeInfo) {
    return castValueToType(castValueToType(value, *sourceTypeInfo), typeInfo);
  } else {
    return castValueToType(value, typeInfo);
  }
}

// Negative values of a passed into a % b will result in negative remainders,
// which will not give us an index into the available loop values. Thus, if the
// index is negative, we must convert it to the appropriate positive value
// before use.
LoopIndex sanitizeUserProvidedLoopIndex(
    const Loop& loop,
    const Integer userProvidedLoopIndex) {
  if (userProvidedLoopIndex >= 0) {
    // Positive, so no adjustment needed.
    return userProvidedLoopIndex;
  } else {
    const LoopCount loopCount = loop.size();
    if (loopCount) {
      // This will return a value between [0, loopCount], which the regular %
      // operator can handle.
      return mod(userProvidedLoopIndex, loopCount) + loopCount;
    } else {
      // No loop, so unable to sanitize, just return as is.
      return userProvidedLoopIndex;
    }
  }
}

std::ostream& operator<<(std::ostream& os, const Loop& loop) {
  os << "{";
  for (const auto& value : loop) {
    os << value << ", ";
  }
  os << "}";
  return os;
}

Loop convertValueToLoop(const Value& value, const PortID portID) {
  // Put value into a loop.
  Loop loop = {value};
  if (diamond::flags::trackValueSourcePorts()) {
    // Mark the value in the loop with this port as the source, if not already
    // set.
    loop.at(0).setSourcePortIDIfNotSet(portID);
  }
  return loop;
}

DLoopMap convertValueMapToLoopMap(const DValueMap& valueMap) {
  DLoopMap loopMap(valueMap.size());
  for (const auto& valuePair : valueMap) {
    loopMap[valuePair.first] =
        convertValueToLoop(valuePair.second, valuePair.first);
  }
  return loopMap;
}

Loop loopRange(
    const Loop& loop,
    const LoopIndex index,
    const LoopCount forUseWithLoopCount) {
  const Integer loopSize = loop.size();
  if (loopSize == 0) {
    return loop;
  }

  const Integer start = index % loopSize;

  if (forUseWithLoopCount == 1) {
    // do this quick for a single element.
    return Loop{valueAtLoopIndex(loop, start)};
  } else if (start == 0 && loopSize == forUseWithLoopCount) {
    // Asking for a loop starting at the start of the same size, so return as
    // is.
    return loop;
  }

  const Integer last = (start + forUseWithLoopCount) < loopSize
      ? (start + forUseWithLoopCount)
      : loopSize;

  // Build the first part of the loop
  Loop::const_iterator itBegin = loop.begin() + start;
  Loop::const_iterator itEnd = loop.begin() + last;
  Loop subLoop = Loop(itBegin, itEnd);

  const Integer elementsRemaining = forUseWithLoopCount - (last - start);
  if (elementsRemaining > 0) {
    // Attach more elements from the beginning of the loop if we need more.
    itBegin = loop.begin();
    itEnd = loop.begin() + std::min(elementsRemaining, start);
    subLoop.insert(subLoop.end(), itBegin, itEnd);
  }

  return subLoop;
}
} // namespace diamond::engine
