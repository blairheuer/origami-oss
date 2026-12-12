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

#import <CoreFoundation/CoreFoundation.h>
#import <CoreGraphics/CoreGraphics.h>

/// A large checkmark path for use in a shape layer.
/// @returns A path to use for a checkmark. This is retained by the function.
CGPathRef deCheckmarkPathLarge(void) CF_RETURNS_NOT_RETAINED;

/// A small checkmark path for use in a shape layer.
/// @returns A path to use for a checkmark. This is retained by the function.
CGPathRef deCheckmarkPathSmall(void) CF_RETURNS_NOT_RETAINED;
