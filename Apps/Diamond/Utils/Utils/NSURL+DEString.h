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

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

/// Returns `nil` when `string` has a character outside the RFC 3986 URL character set or a `%` that doesn't start
/// a percent escape, so the result is the same on every OS.
FOUNDATION_EXPORT NSURL *_Nullable DEURLFromStringRejectingInvalidCharacters(NSString *_Nullable string);

/// Percent-encodes every character outside the RFC 3986 URL character set, keeping existing percent escapes, so the
/// result is the same on every OS. Returns `nil` when a `%` doesn't start a percent escape.
FOUNDATION_EXPORT NSURL *_Nullable DEURLFromStringEncodingInvalidCharacters(NSString *_Nullable string);

NS_ASSUME_NONNULL_END
