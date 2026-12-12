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

#import <MCPServer/DEMCPTool.h>
#import <Utils/DDefines.h>

@class DEDocumentController;
@class DEModelController;

NS_ASSUME_NONNULL_BEGIN

/**
 `runtime_values`: the values a container instance computes right now, read once from the engine without changing what
 the editor shows: each patch's outputs and connected inputs, loop counts, looped ports and patches with errors, by the
 ids and port names of read.
 */
D_FINAL_CLASS
@interface DEMCPRuntimeValuesTool : NSObject <DEMCPTool>

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithDocumentController:(DEDocumentController *)documentController NS_DESIGNATED_INITIALIZER;

/// The tool's result without `document`, for the arguments without `document`. Main thread only; `completion` runs on
/// the main thread once the engine answers, or after 5 seconds without an answer.
+ (void)runtimeValuesWithArguments:(NSDictionary<NSString *, id> *)arguments
                   modelController:(DEModelController *)modelController
                        completion:(DEMCPToolCompletion)completion;

@end

NS_ASSUME_NONNULL_END
