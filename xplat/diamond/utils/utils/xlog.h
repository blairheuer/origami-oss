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

#include <stdio.h>
#include <iostream>
#define LOG_DEBUG "DEBUG"
#define LOG_INFO "INFO"
#define LOG_WARN "WARN"
#define LOG_ERROR "ERROR"
#define LOG_FATAL "FATAL"

#define ORIGAMI_FORCE_LOGGING 0

#if ORIGAMI_FORCE_LOGGING
#define ORIGAMI_RELEASE_DISABLE_LOGGING 0
#elif defined(FBANDROID_BUILD_MODE_OPT)
// Disable logging in opt mode unless forced
#define ORIGAMI_RELEASE_DISABLE_LOGGING 1
#else

#endif


#ifndef DLOGD
#if ORIGAMI_RELEASE_DISABLE_LOGGING
#define DLOGD(...) (void)sizeof(__VA_ARGS__);
#else
#define DLOGD(...) DOLOG(ENABLE_DLOG, LOG_DEBUG, LOG_TAG, __VA_ARGS__)
#endif // ORIGAMI_RELEASE_DISABLE_LOGGING
#endif // DLOGD

#ifndef DLOGI
#ifdef ORIGAMI_RELEASE_DISABLE_LOGGING
#define DLOGI(...) (void)sizeof(__VA_ARGS__);
#else
#define DLOGI(...) DOLOG(ENABLE_DLOG, LOG_INFO, LOG_TAG, __VA_ARGS__)
#endif // ORIGAMI_RELEASE_DISABLE_LOGGING
#endif // DLOGD

#ifndef DLOGW
#define DLOGW(...) DOLOG(ENABLE_DLOG, LOG_WARN, LOG_TAG, __VA_ARGS__)
#endif

#ifndef DLOGE
#define DLOGE(...) DOLOG(ENABLE_DLOG, LOG_ERROR, LOG_TAG, __VA_ARGS__)
#endif

#ifndef DLOGWTF
#define DLOGWTF(...) DOLOG(ENABLE_DLOG, LOG_FATAL, LOG_TAG, __VA_ARGS__)
#endif

#ifndef DOLOG
#define DOLOG(enabled, priority, tag, ...) \
  do {                                     \
    if (enabled) {                         \
      printf("[%s][%s] ", priority, tag);  \
      printf(__VA_ARGS__);                 \
      printf("\n");                        \
    }                                      \
  } while (0);
#endif // DOLOG

#ifndef XOLOGD
#define XOLOGD XOLOG(LOG_DEBUG, LOG_TAG)
#endif

#ifndef XOLOGI
#define XOLOGI XOLOG(LOG_INFO, LOG_TAG)
#endif

#ifndef XOLOGW
#define XOLOGW XOLOG(LOG_WARN, LOG_TAG)
#endif

#ifndef XOLOGE
#define XOLOGE XOLOG(LOG_ERROR, LOG_TAG)
#endif

#ifndef XOLOGWTF
#define XOLOGWTF XOLOG(LOG_FATAL, LOG_TAG)
#endif

#ifndef XOLOG
#ifdef ORIGAMI_RELEASE_DISABLE_LOGGING
// This empty macro will be optimized away by the compiler
#define XOLOG(priority, tag) \
  if (false)                 \
  std::cout
#else
#define XOLOG(priority, tag) \
  std::cout << "[" << priority << "]" << "[" << tag << "] "
#endif // XLOG
#endif // ORIGAMI_RELEASE_DISABLE_LOGGING
