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

D_FINAL_CLASS
@interface DEScriptTemplate : NSObject

D_INIT_AND_NEW_UNAVAILABLE

/// Return a URL from a newly created file with the basic JavaScript Template format or nil if it wasn't able to create the file.
/// This method is not idempotent. It creates a new file in every single call.
+ (nullable NSURL *)scriptFileURL;

@end

NS_ASSUME_NONNULL_END
