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

#import <Utils/DComparisons.h>
#import <Utils/DDefines.h>
#import <diamond/utils/comparisons.h>

#define DSetterReturnIfSameValue(oldValue, newValue)                                                                   \
  if (diamond::comparisons::isEqual(oldValue, newValue))                                                               \
    return;

#define DSetterReturnIfEqualObjects(oldValue, newValue)                                                                \
  if (((oldValue) == (newValue)) || [(oldValue) isEqual:(newValue)])                                                   \
    return;

// Note: Use this only when you are absolutely sure that you want to return if the pointers are equal.
// This will NOT do an object equality check, so you could have two separate objects that are equal, but
// this will not return. You probably want to use `DSetterReturnIfEqualObjects` but this exists so you
// can specify that you really know what you are doing.
#define DSetterReturnIfEqualPointers_DOES_NOT_CHECK_OBJECT_EQUALITY_AND_SHOULD_RARELY_BE_USED(oldValue, newValue)      \
  if (oldValue == newValue)                                                                                            \
    return;
