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

#if __APPLE__

#include "AppleTrace.h"
#include <inttypes.h>
#include <os/log.h>
#include <cassert>

using namespace diamond::performance;

static os_log_t requestOsLog() {
  static auto log =
      os_log_create("com.facebook.origami", OS_LOG_CATEGORY_POINTS_OF_INTEREST);
  return log;
}

TraceScope::TraceScope(const char* n)
    : name_(n), identifier_(os_signpost_id_generate(requestOsLog())) {
  assert(identifier_ != OS_SIGNPOST_ID_INVALID);
  os_signpost_interval_begin(
      requestOsLog(), identifier_, "Interval ", "%s:", name_.c_str());
}

TraceScope::~TraceScope() {
  os_signpost_interval_end(
      requestOsLog(), identifier_, "Interval ", "%s", name_.c_str());
}

TraceEvent::TraceEvent(const char* name, int64_t value) {
  os_signpost_id_t signpost_id = os_signpost_id_generate(requestOsLog());
  os_signpost_event_emit(
      requestOsLog(), signpost_id, "Event ", "%s : %" PRId64, name, value);
}

#endif
