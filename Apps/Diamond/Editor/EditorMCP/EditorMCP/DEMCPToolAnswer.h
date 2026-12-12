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

NS_ASSUME_NONNULL_BEGIN

/// Answers a tool call once: the first result reaches the completion, later ones are dropped. For tools that wait on
/// the engine and also answer when it takes too long. Main thread only.
D_FINAL_CLASS
@interface DEMCPToolAnswer : NSObject

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithCompletion:(DEMCPToolCompletion)completion NS_DESIGNATED_INITIALIZER;

- (void)answer:(DEMCPToolResult *)result;

@end

NS_ASSUME_NONNULL_END
