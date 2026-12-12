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

#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

@interface DEPixelcloudPreferences : NSObject

D_INIT_AND_NEW_UNAVAILABLE;

/// Returns the short code for the given file identifier, if any already stored.
+ (nullable NSString *)shortCodeForFileIdentifier:(nullable NSString *)fileIdentifier;

// Sets (or clears) the short code for teh given file identifier.
+ (void)setShortCode:(nullable NSString *)shortCode forFileIdentifier:(nullable NSString *)fileIdentifier;

@end

NS_ASSUME_NONNULL_END
