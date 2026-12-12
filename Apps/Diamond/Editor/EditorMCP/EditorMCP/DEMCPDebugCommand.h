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

#import <DebugCore/DDebugCommand.h>

NS_ASSUME_NONNULL_BEGIN

/**
 Debug Console `mcp`: calls the MCP server's tools in-process with the same request handler agents reach, and prints the
 requests and results as JSON. Works whether or not the MCP server setting is on.

 - `mcp tools`: the tools, their descriptions and input schemas.
 - `mcp <tool> [<json arguments>]`: one tool call. Without a `document` argument, a tool that takes one gets this
   window's document; the printed request shows what was sent.
 - `mcp send <json-rpc message>`: one raw JSON-RPC message.
 */
@interface DEMCPDebugCommand : DDebugCommand
@end

NS_ASSUME_NONNULL_END
