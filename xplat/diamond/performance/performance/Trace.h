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

// Enable performance trace when you need it.
// on Apple platforms you can collect the data on Instruments
// on Android can collect data on Perfetto UI
#define ENABLE_PERFORMANCE_TRACE 1

#if __APPLE__ && ENABLE_PERFORMANCE_TRACE
#include "apple/AppleTrace.h"
#else

namespace diamond::performance {

/// Implementations on Apple and Android log an interval to Instruments or
/// Perfetto UI The interval is based on the Scope (life time) of the TraceScope
/// object. The Constructor requires a name for the Interval to be logged.
class TraceScope {
 public:
  explicit TraceScope(const char* n) {}
  ~TraceScope() = default;
};

/// Implementation on Apple and Android log an event to Instruments or Perfetto
/// UI The constructor requires a name for the event and a number that will also
/// be logged, it can be a counter or any other identifier. It doesn't need to
/// be unique.
class TraceEvent {
 public:
  explicit TraceEvent(const char* name, int64_t payload) {}
};

} // namespace diamond::performance

#endif
