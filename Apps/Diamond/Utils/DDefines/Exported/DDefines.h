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

#ifndef D_EXTERN
#ifdef __cplusplus
#define D_EXTERN extern "C"
#else
#define D_EXTERN extern
#endif
#endif

// The C++ compiler mangles C function names. extern "C" { /* your C functions */ } prevents this.
// You should wrap all C function prototypes declared in headers with D_EXTERN_C_BEGIN/END, even if
// they are included only from non-cpp files. It's common for these files to start using C++
// features.  Always wrapping the prototypes with _EXTERN_C_BEGIN/END will save someone a headache
// once they need to do this. You do not need to wrap constants, only C functions. See StackOverflow
// for more details:
// http://stackoverflow.com/questions/1041866/in-c-source-what-is-the-effect-of-extern-c
#ifdef __cplusplus
#define D_EXTERN_C_BEGIN extern "C" {
#define D_EXTERN_C_END }
#define D_EXTERN_C extern "C"
#else
#define D_EXTERN_C_BEGIN
#define D_EXTERN_C_END
#define D_EXTERN_C extern
#endif

#ifndef ARRAY_COUNT
#define ARRAY_COUNT(x) sizeof(x) / sizeof(x[0])
#endif

#define IS_OBJECT(T) _Generic((T), id: YES, default: NO)

#ifndef D_FINAL_CLASS
#if defined(__has_attribute) && __has_attribute(objc_subclassing_restricted)
#define D_FINAL_CLASS __attribute__((objc_subclassing_restricted))
#else
#define D_FINAL_CLASS
#endif
#endif

#ifndef D_NOT_DESIGNATED_INITIALIZER
#define D_NOT_DESIGNATED_INITIALIZER __attribute__((unavailable("Must use designated initializer")))
#endif

#if defined(__has_warning) && (defined(__GNUC__) || defined(__clang__))
#define D_DIAGNOSTIC_PUSH _Pragma("GCC diagnostic push")
#define D_DIAGNOSTIC_POP _Pragma("GCC diagnostic pop")
#if __has_warning("-Wcovered-switch-default")
#define D_DIAGNOSTIC_ERROR_COVERED_SWITCH_DEFAULT _Pragma("GCC diagnostic error \"-Wcovered-switch-default\"")
#else
#define D_DIAGNOSTIC_ERROR_COVERED_SWITCH_DEFAULT
#endif
#if __has_warning("-Wswitch-default")
#define D_DIAGNOSTIC_ERROR_SWITCH_DEFAULT _Pragma("GCC diagnostic error \"-Wswitch-default\"")
#else
#define D_DIAGNOSTIC_ERROR_SWITCH_DEFAULT
#endif
#if __has_warning("-Wswitch-enum")
#define D_DIAGNOSTIC_IGNORED_SWITCH_ENUM _Pragma("GCC diagnostic ignored \"-Wswitch-enum\"")
#else
#define D_DIAGNOSTIC_IGNORED_SWITCH_ENUM
#endif
#else
#define D_DIAGNOSTIC_PUSH
#define D_DIAGNOSTIC_POP
#define D_DIAGNOSTIC_ERROR_COVERED_SWITCH_DEFAULT
#define D_DIAGNOSTIC_ERROR_SWITCH_DEFAULT
#define D_DIAGNOSTIC_IGNORED_SWITCH_ENUM
#endif

#ifndef D_NON_EXHAUSTIVE_SWITCH_BEGIN
#define D_NON_EXHAUSTIVE_SWITCH_BEGIN                                                                                  \
  D_DIAGNOSTIC_PUSH                                                                                                    \
  D_DIAGNOSTIC_ERROR_COVERED_SWITCH_DEFAULT                                                                            \
  D_DIAGNOSTIC_ERROR_SWITCH_DEFAULT                                                                                    \
  D_DIAGNOSTIC_IGNORED_SWITCH_ENUM
#endif

#ifndef D_NON_EXHAUSTIVE_SWITCH_END
#define D_NON_EXHAUSTIVE_SWITCH_END D_DIAGNOSTIC_POP
#endif

#ifndef D_INIT_AND_NEW_UNAVAILABLE
#define D_INIT_AND_NEW_UNAVAILABLE                                                                                     \
  -(instancetype)init NS_UNAVAILABLE;                                                                                  \
  +(instancetype) new NS_UNAVAILABLE;
#endif

#ifndef D_INIT_WITH_CODER_UNAVAILABLE
#define D_INIT_WITH_CODER_UNAVAILABLE -(instancetype)initWithCoder : (NSCoder *)coder NS_UNAVAILABLE;
#endif

#ifndef D_INIT_WITH_FRAME_UNAVAILABLE
#define D_INIT_WITH_FRAME_UNAVAILABLE -(instancetype)initWithFrame : (CGRect)frame NS_UNAVAILABLE;
#endif

#ifndef D_INIT_WITH_NIB_NAME_UNAVAILABLE
#define D_INIT_WITH_NIB_NAME_UNAVAILABLE                                                                               \
  -(instancetype)initWithNibName : (nullable NSString *)nibNameOrNil bundle                                            \
    : (nullable NSBundle *)nibBundleOrNil NS_UNAVAILABLE;
#endif

#ifndef D_INIT_WITH_CODER_AND_FRAME_UNAVAILABLE
#define D_INIT_WITH_CODER_AND_FRAME_UNAVAILABLE                                                                        \
  D_INIT_WITH_CODER_UNAVAILABLE                                                                                        \
  D_INIT_WITH_FRAME_UNAVAILABLE
#endif

#ifndef D_INIT_WITH_CODER_AND_NIB_NAME_UNAVAILABLE
#define D_INIT_WITH_CODER_AND_NIB_NAME_UNAVAILABLE                                                                     \
  D_INIT_WITH_CODER_UNAVAILABLE                                                                                        \
  D_INIT_WITH_NIB_NAME_UNAVAILABLE
#endif

#ifndef D_CLASS_KEYPATH
#define D_CLASS_KEYPATH(CLASS, KEY) (((void)(NO && ((void)((CLASS *)(nil)).KEY, NO)), @ #KEY))
#endif
