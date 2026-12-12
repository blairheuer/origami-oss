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

#include <stdbool.h>
#include <stdlib.h>

#ifdef __OBJC__
#import <Foundation/Foundation.h>
#import <dispatch/dispatch.h>
#define DE_REPORT_ASSUME_NONNULL_BEGIN NS_ASSUME_NONNULL_BEGIN
#define DE_REPORT_ASSUME_NONNULL_END NS_ASSUME_NONNULL_END
#define DE_REPORT_NULLABLE _Nullable
#else
#define DE_REPORT_ASSUME_NONNULL_BEGIN
#define DE_REPORT_ASSUME_NONNULL_END
#define DE_REPORT_NULLABLE
#endif

DE_REPORT_ASSUME_NONNULL_BEGIN

#if defined(__cplusplus)
#define DE_REPORT_NOEXCEPT noexcept
#else
#define DE_REPORT_NOEXCEPT
#endif

#if defined(__clang__)
#define DE_REPORT_PRINTF_FORMAT(formatIndex, firstArgumentIndex) \
  __attribute__((format(printf, formatIndex, firstArgumentIndex)))
#else
#define DE_REPORT_PRINTF_FORMAT(formatIndex, firstArgumentIndex)
#endif

enum DEReportSeverity {
  DEReportSeverityWarning,
  DEReportSeverityMustFix,
  DEReportSeverityNotice,
};

enum DEReportThreadScope {
  DEReportThreadScopeCurrent,
  DEReportThreadScopeAll,
};

#if defined(__cplusplus)
using DEReportHook = bool (*)(
    const char* fileName,
    const char* functionName,
    int lineNumber,
    DEReportSeverity severity,
    const char* category,
    const char* message);
using DEReportCrashReportHandler = void (*)(
    DEReportSeverity severity,
    DEReportThreadScope threadScope,
    const char* fileName,
    int lineNumber,
    const char* className,
    const char* functionName,
    const char* message);
#else
typedef enum DEReportSeverity DEReportSeverity;
typedef enum DEReportThreadScope DEReportThreadScope;
typedef bool (*DEReportHook)(
    const char* fileName,
    const char* functionName,
    int lineNumber,
    DEReportSeverity severity,
    const char* category,
    const char* message);
typedef void (*DEReportCrashReportHandler)(
    enum DEReportSeverity severity,
    enum DEReportThreadScope threadScope,
    const char* fileName,
    int lineNumber,
    const char* className,
    const char* functionName,
    const char* message);
#endif

#ifdef __cplusplus
extern "C" {
#endif

void DEReportInstallHookForTesting(DEReportHook DE_REPORT_NULLABLE hook)
    DE_REPORT_NOEXCEPT;

bool DEReportInvokeHookForTesting(
    const char* fileName,
    const char* functionName,
    int lineNumber,
    DEReportSeverity severity,
    const char* category,
    const char* message) DE_REPORT_NOEXCEPT;

void DEReportInstallCrashReportHandler(
    DEReportCrashReportHandler DE_REPORT_NULLABLE handler) DE_REPORT_NOEXCEPT;

bool DEReportInvokeCrashReportHandler(
    DEReportSeverity severity,
    DEReportThreadScope threadScope,
    const char* fileName,
    int lineNumber,
    const char* className,
    const char* functionName,
    const char* message) DE_REPORT_NOEXCEPT;

void DEReportCString(
    const char* fileName,
    const char* functionName,
    int lineNumber,
    DEReportSeverity severity,
    const char* category,
    const char* format,
    ...) DE_REPORT_NOEXCEPT DE_REPORT_PRINTF_FORMAT(6, 7);

#ifdef __OBJC__
void DEReportNSString(
    id _Nullable object,
    const char* fileName,
    const char* functionName,
    int lineNumber,
    DEReportSeverity severity,
    NSString* format,
    ...) NS_FORMAT_FUNCTION(6, 7);

void DEReportMessageFromSwift(
    NSString* message,
    NSString* fileName,
    NSInteger lineNumber,
    NSString* functionName,
    DEReportSeverity severity);

static inline void DEMarkQueue(dispatch_queue_t queue) {
  dispatch_queue_set_specific(
      queue, (__bridge void*)queue, (__bridge void*)queue, NULL);
}

static inline BOOL DEIsOnMarkedQueue(
    dispatch_queue_t DE_REPORT_NULLABLE queue) {
  return queue != nil &&
      dispatch_get_specific((__bridge void*)queue) == (__bridge void*)queue;
}
#endif

#ifdef __cplusplus
}
#endif

#if !defined(DE_REPORT_ENABLED)
#define DE_REPORT_ENABLED 1
#endif

#if DE_REPORT_ENABLED

#define DEReportCStringMustFix(format, ...) \
  do {                                      \
    DEReportCString(                        \
        __FILE__,                           \
        __func__,                           \
        __LINE__,                           \
        DEReportSeverityMustFix,            \
        "origami",                          \
        format,                             \
        ##__VA_ARGS__);                     \
  } while (false)
#define DEReportCStringWarning(format, ...) \
  do {                                      \
    DEReportCString(                        \
        __FILE__,                           \
        __func__,                           \
        __LINE__,                           \
        DEReportSeverityWarning,            \
        "origami",                          \
        format,                             \
        ##__VA_ARGS__);                     \
  } while (false)
#define DEReportCStringMustFixIf(condition, format, ...) \
  do {                                                   \
    if (condition) {                                     \
      DEReportCStringMustFix(format, ##__VA_ARGS__);     \
    }                                                    \
  } while (false)
#define DEReportCStringMustFixIfNot(condition, format, ...) \
  do {                                                      \
    if (!(condition)) {                                     \
      DEReportCStringMustFix(format, ##__VA_ARGS__);        \
    }                                                       \
  } while (false)
#define DEReportCStringWarningIf(condition, format, ...) \
  do {                                                   \
    if (condition) {                                     \
      DEReportCStringWarning(format, ##__VA_ARGS__);     \
    }                                                    \
  } while (false)
#define DEReportCStringWarningIfNot(condition, format, ...) \
  do {                                                      \
    if (!(condition)) {                                     \
      DEReportCStringWarning(format, ##__VA_ARGS__);        \
    }                                                       \
  } while (false)

#ifdef __OBJC__
#define DEReportMustFix(format, ...) \
  do {                               \
    DEReportNSString(                \
        self,                        \
        __FILE__,                    \
        __func__,                    \
        __LINE__,                    \
        DEReportSeverityMustFix,     \
        format,                      \
        ##__VA_ARGS__);              \
  } while (false)
#define DECReportMustFix(format, ...) \
  do {                                \
    DEReportNSString(                 \
        nil,                          \
        __FILE__,                     \
        __func__,                     \
        __LINE__,                     \
        DEReportSeverityMustFix,      \
        format,                       \
        ##__VA_ARGS__);               \
  } while (false)
#define DEReportWarning(format, ...) \
  do {                               \
    DEReportNSString(                \
        self,                        \
        __FILE__,                    \
        __func__,                    \
        __LINE__,                    \
        DEReportSeverityWarning,     \
        format,                      \
        ##__VA_ARGS__);              \
  } while (false)
#define DECReportWarning(format, ...) \
  do {                                \
    DEReportNSString(                 \
        nil,                          \
        __FILE__,                     \
        __func__,                     \
        __LINE__,                     \
        DEReportSeverityWarning,      \
        format,                       \
        ##__VA_ARGS__);               \
  } while (false)
#else
#define DEReportMustFix(format, ...) \
  do {                               \
    DEReportCString(                 \
        __FILE__,                    \
        __func__,                    \
        __LINE__,                    \
        DEReportSeverityMustFix,     \
        "origami",                   \
        format,                      \
        ##__VA_ARGS__);              \
  } while (false)
#define DECReportMustFix(format, ...) DEReportMustFix(format, ##__VA_ARGS__)
#define DEReportWarning(format, ...) \
  do {                               \
    DEReportCString(                 \
        __FILE__,                    \
        __func__,                    \
        __LINE__,                    \
        DEReportSeverityWarning,     \
        "origami",                   \
        format,                      \
        ##__VA_ARGS__);              \
  } while (false)
#define DECReportWarning(format, ...) DEReportWarning(format, ##__VA_ARGS__)
#endif

#define DEReportMustFixIf(condition, format, ...) \
  do {                                            \
    if (condition) {                              \
      DEReportMustFix(format, ##__VA_ARGS__);     \
    }                                             \
  } while (false)
#define DECReportMustFixIf(condition, format, ...) \
  do {                                             \
    if (condition) {                               \
      DECReportMustFix(format, ##__VA_ARGS__);     \
    }                                              \
  } while (false)
#define DEReportMustFixIfNot(condition, format, ...) \
  do {                                               \
    if (!(condition)) {                              \
      DEReportMustFix(format, ##__VA_ARGS__);        \
    }                                                \
  } while (false)
#define DECReportMustFixIfNot(condition, format, ...) \
  do {                                                \
    if (!(condition)) {                               \
      DECReportMustFix(format, ##__VA_ARGS__);        \
    }                                                 \
  } while (false)
#define DEReportWarningIf(condition, format, ...) \
  do {                                            \
    if (condition) {                              \
      DEReportWarning(format, ##__VA_ARGS__);     \
    }                                             \
  } while (false)
#define DECReportWarningIf(condition, format, ...) \
  do {                                             \
    if (condition) {                               \
      DECReportWarning(format, ##__VA_ARGS__);     \
    }                                              \
  } while (false)
#define DEReportWarningIfNot(condition, format, ...) \
  do {                                               \
    if (!(condition)) {                              \
      DEReportWarning(format, ##__VA_ARGS__);        \
    }                                                \
  } while (false)
#define DECReportWarningIfNot(condition, format, ...) \
  do {                                                \
    if (!(condition)) {                               \
      DECReportWarning(format, ##__VA_ARGS__);        \
    }                                                 \
  } while (false)

#ifdef __OBJC__
#define DEReportMustFixIfNil(object, format, ...) \
  DEReportMustFixIf((object) == nil, format, ##__VA_ARGS__)
#define DECReportMustFixIfNil(object, format, ...) \
  DECReportMustFixIf((object) == nil, format, ##__VA_ARGS__)
#define DEReportMustFixIfNotNil(object, format, ...) \
  DEReportMustFixIf((object) != nil, format, ##__VA_ARGS__)
#define DECReportMustFixIfNotNil(object, format, ...) \
  DECReportMustFixIf((object) != nil, format, ##__VA_ARGS__)
#define DEReportMustFixIfEmptyString(string, format, ...) \
  DEReportMustFixIf([(string) length] == 0, format, ##__VA_ARGS__)
#define DECReportMustFixIfEmptyString(string, format, ...) \
  DECReportMustFixIf([(string) length] == 0, format, ##__VA_ARGS__)
#define DEReportMustFixIfTrue(condition, format, ...) \
  DEReportMustFixIf(condition, format, ##__VA_ARGS__)
#define DECReportMustFixIfTrue(condition, format, ...) \
  DECReportMustFixIf(condition, format, ##__VA_ARGS__)
#define DEReportMustFixIfFalse(condition, format, ...) \
  DEReportMustFixIfNot(condition, format, ##__VA_ARGS__)
#define DECReportMustFixIfFalse(condition, format, ...) \
  DECReportMustFixIfNot(condition, format, ##__VA_ARGS__)
#define DEReportWarningIfNil(object, format, ...) \
  DEReportWarningIf((object) == nil, format, ##__VA_ARGS__)
#define DECReportWarningIfNil(object, format, ...) \
  DECReportWarningIf((object) == nil, format, ##__VA_ARGS__)
#define DEReportWarningIfTrue(condition, format, ...) \
  DEReportWarningIf(condition, format, ##__VA_ARGS__)
#define DECReportWarningIfTrue(condition, format, ...) \
  DECReportWarningIf(condition, format, ##__VA_ARGS__)
#define DEReportWarningIfFalse(condition, format, ...) \
  DEReportWarningIfNot(condition, format, ##__VA_ARGS__)
#define DECReportWarningIfFalse(condition, format, ...) \
  DECReportWarningIfNot(condition, format, ##__VA_ARGS__)

#define DECCastNonnullOrReportWarning(value)                      \
  ({                                                              \
    __typeof__(*(value))* _Nonnull deNonnullValue =               \
        (__typeof__(*(value))* _Nonnull)(value);                  \
    DECReportWarningIfNot(                                        \
        deNonnullValue, @"" #value " was unexpectedly nil/NULL"); \
    deNonnullValue;                                               \
  })
#define DECastNonnullOrReportMustFix(value)                       \
  ({                                                              \
    __typeof__(*(value))* _Nonnull deNonnullValue =               \
        (__typeof__(*(value))* _Nonnull)(value);                  \
    DEReportMustFixIfNot(                                         \
        deNonnullValue, @"" #value " was unexpectedly nil/NULL"); \
    deNonnullValue;                                               \
  })
#define DECCastNonnullOrReportMustFix(value)                      \
  ({                                                              \
    __typeof__(*(value))* _Nonnull deNonnullValue =               \
        (__typeof__(*(value))* _Nonnull)(value);                  \
    DECReportMustFixIfNot(                                        \
        deNonnullValue, @"" #value " was unexpectedly nil/NULL"); \
    deNonnullValue;                                               \
  })

#define DEReportMustFixIfMainThread() \
  DEReportMustFixIf(                  \
      NSThread.isMainThread,          \
      @"This method must be called off the main thread")
#define DECReportMustFixIfMainThread() \
  DECReportMustFixIf(                  \
      NSThread.isMainThread,           \
      @"This method must be called off the main thread")
#define DEReportMustFixIfNotMainThread() \
  DEReportMustFixIfNot(                  \
      NSThread.isMainThread, @"This method must be called on the main thread")
#define DECReportMustFixIfNotMainThread() \
  DECReportMustFixIfNot(                  \
      NSThread.isMainThread, @"This method must be called on the main thread")
#define DEReportMustFixIfNotOnMarkedQueue(queue) \
  DEReportMustFixIfNot(                          \
      DEIsOnMarkedQueue(queue),                  \
      @"This method must be called on a particular queue")
#define DECReportMustFixIfNotOnMarkedQueue(queue) \
  DECReportMustFixIfNot(                          \
      DEIsOnMarkedQueue(queue),                   \
      @"This method must be called on a particular queue")
#define DE_SWITCH_UNEXPECTED_VALUE_REPORT(valueType, unexpectedValue)      \
  do {                                                                     \
    valueType deUnexpectedValue = (unexpectedValue);                       \
    DECReportMustFix(                                                      \
        @"Unexpected " #valueType " value: %ld", (long)deUnexpectedValue); \
  } while (false)
#define DE_SWITCH_UNEXPECTED_VALUE_REPORT_AND_ABORT(               \
    valueType, unexpectedValue)                                    \
  do {                                                             \
    DE_SWITCH_UNEXPECTED_VALUE_REPORT(valueType, unexpectedValue); \
    abort();                                                       \
  } while (false)
#endif

#else

#define DEReportCStringMustFix(...) \
  do {                              \
  } while (false)
#define DEReportCStringWarning(...) \
  do {                              \
  } while (false)
#define DEReportCStringMustFixIf(...) \
  do {                                \
  } while (false)
#define DEReportCStringMustFixIfNot(...) \
  do {                                   \
  } while (false)
#define DEReportCStringWarningIf(...) \
  do {                                \
  } while (false)
#define DEReportCStringWarningIfNot(...) \
  do {                                   \
  } while (false)
#define DEReportMustFix(...) \
  do {                       \
  } while (false)
#define DECReportMustFix(...) \
  do {                        \
  } while (false)
#define DEReportWarning(...) \
  do {                       \
  } while (false)
#define DECReportWarning(...) \
  do {                        \
  } while (false)
#define DEReportMustFixIf(...) \
  do {                         \
  } while (false)
#define DECReportMustFixIf(...) \
  do {                          \
  } while (false)
#define DEReportMustFixIfNot(...) \
  do {                            \
  } while (false)
#define DECReportMustFixIfNot(...) \
  do {                             \
  } while (false)
#define DEReportWarningIf(...) \
  do {                         \
  } while (false)
#define DECReportWarningIf(...) \
  do {                          \
  } while (false)
#define DEReportWarningIfNot(...) \
  do {                            \
  } while (false)
#define DECReportWarningIfNot(...) \
  do {                             \
  } while (false)

#ifdef __OBJC__
#define DEReportMustFixIfNil(...) \
  do {                            \
  } while (false)
#define DECReportMustFixIfNil(...) \
  do {                             \
  } while (false)
#define DEReportMustFixIfNotNil(...) \
  do {                               \
  } while (false)
#define DECReportMustFixIfNotNil(...) \
  do {                                \
  } while (false)
#define DEReportMustFixIfEmptyString(...) \
  do {                                    \
  } while (false)
#define DECReportMustFixIfEmptyString(...) \
  do {                                     \
  } while (false)
#define DEReportMustFixIfTrue(...) \
  do {                             \
  } while (false)
#define DECReportMustFixIfTrue(...) \
  do {                              \
  } while (false)
#define DEReportMustFixIfFalse(...) \
  do {                              \
  } while (false)
#define DECReportMustFixIfFalse(...) \
  do {                               \
  } while (false)
#define DEReportWarningIfNil(...) \
  do {                            \
  } while (false)
#define DECReportWarningIfNil(...) \
  do {                             \
  } while (false)
#define DEReportWarningIfTrue(...) \
  do {                             \
  } while (false)
#define DECReportWarningIfTrue(...) \
  do {                              \
  } while (false)
#define DEReportWarningIfFalse(...) \
  do {                              \
  } while (false)
#define DECReportWarningIfFalse(...) \
  do {                               \
  } while (false)
#define DECCastNonnullOrReportWarning(value)        \
  ({                                                \
    __typeof__(*(value))* _Nonnull deNonnullValue = \
        (__typeof__(*(value))* _Nonnull)(value);    \
    deNonnullValue;                                 \
  })
#define DECastNonnullOrReportMustFix(value)         \
  ({                                                \
    __typeof__(*(value))* _Nonnull deNonnullValue = \
        (__typeof__(*(value))* _Nonnull)(value);    \
    deNonnullValue;                                 \
  })
#define DECCastNonnullOrReportMustFix(value)        \
  ({                                                \
    __typeof__(*(value))* _Nonnull deNonnullValue = \
        (__typeof__(*(value))* _Nonnull)(value);    \
    deNonnullValue;                                 \
  })
#define DEReportMustFixIfMainThread() \
  do {                                \
  } while (false)
#define DECReportMustFixIfMainThread() \
  do {                                 \
  } while (false)
#define DEReportMustFixIfNotMainThread() \
  do {                                   \
  } while (false)
#define DECReportMustFixIfNotMainThread() \
  do {                                    \
  } while (false)
#define DEReportMustFixIfNotOnMarkedQueue(...) \
  do {                                         \
  } while (false)
#define DECReportMustFixIfNotOnMarkedQueue(...) \
  do {                                          \
  } while (false)
#define DE_SWITCH_UNEXPECTED_VALUE_REPORT(...) \
  do {                                         \
  } while (false)
#define DE_SWITCH_UNEXPECTED_VALUE_REPORT_AND_ABORT(...) \
  do {                                                   \
    abort();                                             \
  } while (false)
#endif

#endif

DE_REPORT_ASSUME_NONNULL_END

#undef DE_REPORT_PRINTF_FORMAT
#undef DE_REPORT_NOEXCEPT
#undef DE_REPORT_NULLABLE
#undef DE_REPORT_ASSUME_NONNULL_END
#undef DE_REPORT_ASSUME_NONNULL_BEGIN
