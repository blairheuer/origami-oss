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

#include <memory>

#import <Foundation/Foundation.h>

#import <Model/DEPatchModel.h>
#import <diamond/jscore/jsi_patch.h>

@class DETypeInfo;

NS_ASSUME_NONNULL_BEGIN

@interface DEPatchInstance (JS)

/// Updates a JavaScript Patch  inputs & outputs based on the JSIPatch.
- (instancetype)modelFromJSIPatch:(const std::shared_ptr<diamond::js::JSIPatch> &)patch;

/// Updates a JavaScript Patch inputs & outputs based on a JavaScript script.
- (nullable instancetype)modelWithPortsFromScript:(NSString *)script error:(NSString *_Nullable *_Nullable)error;

/// Updates a JavaScript Patch inputs & outputs based on a JavaScript script while preferring a concrete variant type.
- (nullable instancetype)modelWithPortsFromScript:(NSString *)script
                                preferredTypeInfo:(nullable DETypeInfo *)preferredTypeInfo
                                            error:(NSString *_Nullable *_Nullable)error;

/// Returns the currently materialized concrete type for JS variant ports, if any.
- (nullable DETypeInfo *)javaScriptSelectedVariantTypeInfo;

@end

NS_ASSUME_NONNULL_END
