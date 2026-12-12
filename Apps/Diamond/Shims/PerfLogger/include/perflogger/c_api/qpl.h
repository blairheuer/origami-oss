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

// No-op performance markers. The open-source build records no performance
// data; these functions keep the instrumented call sites compiling.

#pragma once

#include <stdbool.h>
#include <stdint.h>
#include <time.h>

typedef enum {
  QPLLogLevelDebug = 9,
  QPLLogLevelInfo = 7,
  QPLLogLevelWarn = 5,
  QPLLogLevelError = 3,
  QPLLogLevelFatal = 1
} QPLLogLevel;

typedef enum {
  QPLCancelOnBackground = true,
  QPLDoNotCancelOnBackground = false,
} QPLCancelLogic;

/// Milliseconds on a monotonic clock.
typedef int64_t QPLTimestamp;

static const int32_t kQPLDefaultInstanceKey = 0;

static inline QPLTimestamp QPLGetTimestamp(void)
{
  struct timespec now;
  clock_gettime(CLOCK_MONOTONIC, &now);
  return (QPLTimestamp)now.tv_sec * 1000 + now.tv_nsec / 1000000;
}

static inline bool QPLMarkerStart(int32_t markerId, int32_t instanceKey)
{
  (void)markerId;
  (void)instanceKey;
  return false;
}

static inline bool
QPLMarkerStartEx(int32_t markerId, int32_t instanceKey, QPLTimestamp timestamp, QPLCancelLogic cancelLogic)
{
  (void)markerId;
  (void)instanceKey;
  (void)timestamp;
  (void)cancelLogic;
  return false;
}

static inline void QPLMarkerPoint(int32_t markerId, int32_t instanceKey, const char *_Nullable name, QPLLogLevel level)
{
  (void)markerId;
  (void)instanceKey;
  (void)name;
  (void)level;
}

static inline void QPLMarkerEnd(int32_t markerId, int32_t instanceKey, int16_t actionId)
{
  (void)markerId;
  (void)instanceKey;
  (void)actionId;
}

static inline void QPLMarkerDrop(int32_t markerId, int32_t instanceKey)
{
  (void)markerId;
  (void)instanceKey;
}

static inline bool QPLMarkerIsOn(int32_t markerId, int32_t instanceKey)
{
  (void)markerId;
  (void)instanceKey;
  return false;
}
