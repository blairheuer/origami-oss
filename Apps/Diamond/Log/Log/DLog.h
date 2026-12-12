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

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

typedef NS_ENUM(NSInteger, DLogLevel) {
  DLogLevelOff,
  DLogLevelError,
  DLogLevelWarning,
  DLogLevelInfo,
  DLogLevelDebug,
  DLogLevelVerbose,
};

FOUNDATION_EXPORT DLogLevel DLogGetDefaultLevel(void);
FOUNDATION_EXPORT void DLogSetDefaultLevel(DLogLevel level);

#ifdef ENABLE_LOGGING

FOUNDATION_EXPORT void DLogMessage(DLogLevel level, const char *file, int line, NSString *format, ...)
  NS_FORMAT_FUNCTION(4, 5);

#define D_LOG_MAYBE(level, frmt, ...)                                                                                  \
  do {                                                                                                                 \
    if ((level) <= DLogGetDefaultLevel()) {                                                                            \
      DLogMessage((level), __FILE__, __LINE__, frmt, ##__VA_ARGS__);                                                   \
    }                                                                                                                  \
  } while (0)
#define DLogError(frmt, ...) D_LOG_MAYBE(DLogLevelError, frmt, ##__VA_ARGS__)
#define DLogWarn(frmt, ...) D_LOG_MAYBE(DLogLevelWarning, frmt, ##__VA_ARGS__)
#define DLogInfo(frmt, ...) D_LOG_MAYBE(DLogLevelInfo, frmt, ##__VA_ARGS__)
#define DLogDebug(frmt, ...) D_LOG_MAYBE(DLogLevelDebug, frmt, ##__VA_ARGS__)
#define DLogVerbose(frmt, ...) D_LOG_MAYBE(DLogLevelVerbose, frmt, ##__VA_ARGS__)
#define DCLogError(frmt, ...) DLogError(frmt, ##__VA_ARGS__)
#define DCLogWarn(frmt, ...) DLogWarn(frmt, ##__VA_ARGS__)
#define DCLogInfo(frmt, ...) DLogInfo(frmt, ##__VA_ARGS__)
#define DCLogDebug(frmt, ...) DLogDebug(frmt, ##__VA_ARGS__)
#define DCLogVerbose(frmt, ...) DLogVerbose(frmt, ##__VA_ARGS__)

#else

#define DLogError(...)                                                                                                 \
  do {                                                                                                                 \
  } while (0)
#define DLogWarn(...)                                                                                                  \
  do {                                                                                                                 \
  } while (0)
#define DLogInfo(...)                                                                                                  \
  do {                                                                                                                 \
  } while (0)
#define DLogDebug(...)                                                                                                 \
  do {                                                                                                                 \
  } while (0)
#define DLogVerbose(...)                                                                                               \
  do {                                                                                                                 \
  } while (0)
#define DCLogError(...)                                                                                                \
  do {                                                                                                                 \
  } while (0)
#define DCLogWarn(...)                                                                                                 \
  do {                                                                                                                 \
  } while (0)
#define DCLogInfo(...)                                                                                                 \
  do {                                                                                                                 \
  } while (0)
#define DCLogDebug(...)                                                                                                \
  do {                                                                                                                 \
  } while (0)
#define DCLogVerbose(...)                                                                                              \
  do {                                                                                                                 \
  } while (0)

#endif

NS_ASSUME_NONNULL_END
