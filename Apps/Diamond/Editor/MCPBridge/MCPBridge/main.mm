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

#import <signal.h>
#import <stdio.h>
#import <stdlib.h>

#import <Foundation/Foundation.h>

#import <MCPBridgeCore/DEMCPBridgeCommandLine.h>
#import <MCPBridgeCore/DEMCPBridgePaths.h>
#import <MCPBridgeCore/DEMCPBridgeRouter.h>
#import <MCPBridgeCore/DEMCPBridgeSocketInstanceProvider.h>

NS_ASSUME_NONNULL_BEGIN

// origami-mcp: the stdio MCP server that agents launch. It relays each line from stdin to the running Origami Studio
// instances and writes their answers to stdout, one JSON-RPC message per line. With a command (`origami-mcp help`), it
// makes one request by hand and prints the answer as pretty JSON.
int main(int argc, const char *_Nonnull argv[_Nonnull])
{
  @autoreleasepool {
    signal(SIGPIPE, SIG_IGN);
    auto *const provider =
      [[DEMCPBridgeSocketInstanceProvider alloc] initWithDirectoryPath:DEMCPBridgeSocketDirectoryPath()];
    auto *const router = [[DEMCPBridgeRouter alloc] initWithInstanceProvider:provider];

    if (argc > 1) {
      NSArray<NSString *> *const processArguments = NSProcessInfo.processInfo.arguments;
      NSArray<NSString *> *const arguments =
        [processArguments subarrayWithRange:NSMakeRange(1, processArguments.count - 1)];
      auto *const commandLine = [[DEMCPBridgeCommandLine alloc] initWithRouter:router
        output:^(NSString *text) {
          fprintf(stdout, "%s\n", text.UTF8String);
        }
        error:^(NSString *text) {
          fprintf(stderr, "%s\n", text.UTF8String);
        }];
      return [commandLine runWithArguments:arguments];
    }

    char *line = nullptr;
    size_t capacity = 0;
    ssize_t length = 0;
    while ((length = getline(&line, &capacity, stdin)) > 0) {
      @autoreleasepool {
        while (length > 0 && (line[length - 1] == '\n' || line[length - 1] == '\r')) {
          length--;
        }
        if (length == 0) {
          continue;
        }
        NSData *const response = [router responseForMessage:[NSData dataWithBytes:line
                                                                           length:static_cast<NSUInteger>(length)]];
        if (response) {
          fwrite(response.bytes, 1, response.length, stdout);
          fputc('\n', stdout);
          fflush(stdout);
        }
      }
    }
    free(line);
  }
  return 0;
}

NS_ASSUME_NONNULL_END
