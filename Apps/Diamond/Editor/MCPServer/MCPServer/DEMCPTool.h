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

@class DEMCPToolResult;

NS_ASSUME_NONNULL_BEGIN

typedef void (^DEMCPToolCompletion)(DEMCPToolResult *result);

/// A tool that MCP clients can call. Every method is called on the main thread.
@protocol DEMCPTool <NSObject>

/// The name clients call the tool by, e.g. "list_documents".
@property (nonatomic, readonly, copy) NSString *name;

/// What the tool does, written for the agent deciding whether to call it.
@property (nonatomic, readonly, copy) NSString *toolDescription;

/// The JSON Schema of the arguments object.
@property (nonatomic, readonly, copy) NSDictionary<NSString *, id> *inputSchema;

/// Answers a call. `completion` must be called exactly once, on the main thread, immediately or later (for a tool that
/// waits on the engine).
- (void)resultForArguments:(NSDictionary<NSString *, id> *)arguments completion:(DEMCPToolCompletion)completion;

@end

NS_ASSUME_NONNULL_END
