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

/**
 Answers Model Context Protocol messages (JSON-RPC 2.0) without knowing how they arrive: the lifecycle (`initialize`,
 `ping`, notifications) and the tools capability (`tools/list`, `tools/call`). Main thread only.
 */
D_FINAL_CLASS
@interface DEMCPRequestHandler : NSObject

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithServerName:(NSString *)serverName
                     serverVersion:(NSString *)serverVersion
                      instructions:(NSString *)instructions
                             tools:(NSArray<id<DEMCPTool>> *)tools NS_DESIGNATED_INITIALIZER;

/// The protocol versions this server speaks, newest first. `initialize` picks the client's if listed, else the newest.
+ (NSArray<NSString *> *)supportedProtocolVersions;

/// Handles one message (a single line, without its newline). `completion` gets the serialized response, or nil for a
/// notification, on the main thread: immediately, or once the tool called answers.
- (void)handleMessage:(NSData *)message completion:(void (^)(NSData *_Nullable response))completion;

/// The `tools/list` entries: name, description and input schema of each tool.
- (NSArray<NSDictionary<NSString *, id> *> *)toolDefinitions;

@end

NS_ASSUME_NONNULL_END
