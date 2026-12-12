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

#import <MCPBridgeCore/DEMCPBridgeRouter.h>
#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

typedef void (^DEMCPBridgeCommandLineWriter)(NSString *text);

/**
 `origami-mcp <command>`: talk to the running Origami Studio instances by hand, through the same router agents use, and
 see their answers as pretty-printed JSON.

 - `tools`: every tool with its description and input schema.
 - `call <tool> [<json arguments>]`: one tool call; prints the tool's result. Exit status 1 when the tool fails.
 - `send <json-rpc message>`: one raw JSON-RPC message; prints the raw response.
 - `run <file | ->`: one request per line, either a JSON-RPC message or `<tool> [<json arguments>]`; blank lines and
   lines starting with `#` are skipped. Prints each request and its result.
 */
D_FINAL_CLASS
@interface DEMCPBridgeCommandLine : NSObject

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithRouter:(DEMCPBridgeRouter *)router
                        output:(DEMCPBridgeCommandLineWriter)output
                         error:(DEMCPBridgeCommandLineWriter)error NS_DESIGNATED_INITIALIZER;

/// Runs one command (the arguments after the program name). Returns the exit status.
- (int)runWithArguments:(NSArray<NSString *> *)arguments;

@end

NS_ASSUME_NONNULL_END
