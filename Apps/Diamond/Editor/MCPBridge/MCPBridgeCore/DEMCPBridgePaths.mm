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

#import "DEMCPBridgePaths.h"

NS_ASSUME_NONNULL_BEGIN

static NSString *_origamiStudioSupportPath(void)
{
  NSString *const applicationSupportPath =
    NSSearchPathForDirectoriesInDomains(NSApplicationSupportDirectory, NSUserDomainMask, YES).firstObject
    ?: [NSHomeDirectory() stringByAppendingPathComponent:@"Library/Application Support"];
  return [applicationSupportPath stringByAppendingPathComponent:@"Origami Studio"];
}

NSString *DEMCPBridgeSocketDirectoryPath(void)
{
  return [_origamiStudioSupportPath() stringByAppendingPathComponent:@"MCP"];
}

NSString *DEMCPBridgeStableHelperPath(void)
{
  return [_origamiStudioSupportPath() stringByAppendingPathComponent:@"bin/origami-mcp"];
}

NS_ASSUME_NONNULL_END
