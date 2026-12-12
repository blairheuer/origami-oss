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

#import "DLog.h"

#import <os/log.h>
#import <pthread.h>
#import <stdatomic.h>

NS_ASSUME_NONNULL_BEGIN

static NSString *const kDLogDefaultLevelKey = @"DLogDefaultLevel";
static atomic_int sDefaultLogLevel = DLogLevelDebug;
static pthread_once_t sDefaultLogLevelOnceToken = PTHREAD_ONCE_INIT;

static void DLogInitializeDefaultLevel(void)
{
  NSNumber *const savedLevel = [NSUserDefaults.standardUserDefaults objectForKey:kDLogDefaultLevelKey];
  if (savedLevel != nil && savedLevel.integerValue >= DLogLevelOff && savedLevel.integerValue <= DLogLevelVerbose) {
    atomic_store_explicit(&sDefaultLogLevel, (DLogLevel)savedLevel.integerValue, memory_order_relaxed);
  }
}

DLogLevel DLogGetDefaultLevel(void)
{
  pthread_once(&sDefaultLogLevelOnceToken, DLogInitializeDefaultLevel);
  return (DLogLevel)atomic_load_explicit(&sDefaultLogLevel, memory_order_relaxed);
}

void DLogSetDefaultLevel(DLogLevel level)
{
  pthread_once(&sDefaultLogLevelOnceToken, DLogInitializeDefaultLevel);
  atomic_store_explicit(&sDefaultLogLevel, level, memory_order_relaxed);
  [NSUserDefaults.standardUserDefaults setObject:@(level) forKey:kDLogDefaultLevelKey];
}

#ifdef ENABLE_LOGGING

static os_log_t sDLogObject;
static pthread_once_t sDLogObjectOnceToken = PTHREAD_ONCE_INIT;

static void DLogInitializeObject(void)
{
  NSString *const subsystem = NSBundle.mainBundle.bundleIdentifier ?: @"com.facebook.Origami";
  const char *const subsystemName = subsystem.UTF8String;
  sDLogObject = os_log_create(subsystemName != NULL ? subsystemName : "com.facebook.Origami", "DLog");
}

static os_log_t DLogObject(void)
{
  pthread_once(&sDLogObjectOnceToken, DLogInitializeObject);
  return sDLogObject;
}

static os_log_type_t DLogType(DLogLevel level)
{
  switch (level) {
    case DLogLevelError:
      return OS_LOG_TYPE_ERROR;
    case DLogLevelWarning:
      return OS_LOG_TYPE_DEFAULT;
    case DLogLevelInfo:
      return OS_LOG_TYPE_INFO;
    case DLogLevelDebug:
    case DLogLevelVerbose:
      return OS_LOG_TYPE_DEBUG;
    case DLogLevelOff:
    default:
      return OS_LOG_TYPE_DEFAULT;
  }
}

void DLogMessage(DLogLevel level, const char *file, int line, NSString *format, ...)
{
  if (level == DLogLevelOff || level > DLogGetDefaultLevel()) {
    return;
  }

  const os_log_type_t type = DLogType(level);
  os_log_t const log = DLogObject();
  if (!os_log_type_enabled(log, type)) {
    return;
  }

  va_list arguments;
  va_start(arguments, format);
  NSString *const message = [[NSString alloc] initWithFormat:format arguments:arguments];
  va_end(arguments);

  os_log_with_type(log, type, "%{public}s:%d %{public}@", file, line, message);
}

#endif

NS_ASSUME_NONNULL_END
