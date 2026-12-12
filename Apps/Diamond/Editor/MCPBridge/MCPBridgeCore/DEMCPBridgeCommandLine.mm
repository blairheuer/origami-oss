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

#import "DEMCPBridgeCommandLine.h"

#import <Utils/DESafeAccess.h>
#import <Utils/NSArray+DAdditions.h>

NS_ASSUME_NONNULL_BEGIN

static NSString *const kDEMCPBridgeCommandLineUsage =
  @"Usage: origami-mcp [<command>]\n"
  @"  (no command)                     Run as the stdio MCP server agents launch.\n"
  @"  tools                            List the tools with their descriptions and input schemas.\n"
  @"  call <tool> [<json arguments>]   Call one tool and print its result.\n"
  @"  send <json-rpc message>          Send one raw JSON-RPC message and print the raw response.\n"
  @"  run <file | ->                   Run one request per line: a JSON-RPC message or `<tool> [<json arguments>]`.\n"
  @"                                   Blank lines and lines starting with # are skipped.\n"
  @"Example: origami-mcp call read '{\"document\":\"w6w55\"}'";

static NSString *_prettyJSON(id object)
{
  NSData *const data =
    [NSJSONSerialization dataWithJSONObject:object
                                    options:NSJSONWritingPrettyPrinted | NSJSONWritingSortedKeys |
                                    NSJSONWritingWithoutEscapingSlashes | NSJSONWritingFragmentsAllowed
                                      error:nil];
  NSString *const string = data ? [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding] : nil;
  return string ?: [object description];
}

static id _Nullable _parsedJSON(NSString *string)
{
  NSData *const data = [string dataUsingEncoding:NSUTF8StringEncoding];
  return data ? [NSJSONSerialization JSONObjectWithData:data options:NSJSONReadingFragmentsAllowed error:nil] : nil;
}

/// The parser's own explanation (such as "Unexpected character 'x' around line 1, column 3."), which says where the JSON
/// is wrong, rather than the generic localized description.
static NSString *_JSONErrorDescription(NSError *_Nullable error)
{
  return DESafeString(error.userInfo[NSDebugDescriptionErrorKey]) ?: error.localizedDescription ?: @"unknown error";
}

@implementation DEMCPBridgeCommandLine {
  DEMCPBridgeRouter *_router;
  DEMCPBridgeCommandLineWriter _output;
  DEMCPBridgeCommandLineWriter _error;
  NSInteger _nextRequestID;
}

- (instancetype)initWithRouter:(DEMCPBridgeRouter *)router
                        output:(DEMCPBridgeCommandLineWriter)output
                         error:(DEMCPBridgeCommandLineWriter)error
{
  self = [super init];
  if (self) {
    _router = router;
    _output = [output copy];
    _error = [error copy];
    _nextRequestID = 1;
  }
  return self;
}

- (int)runWithArguments:(NSArray<NSString *> *)arguments
{
  NSString *const command = arguments.firstObject;
  NSArray<NSString *> *const rest =
    arguments.count > 1 ? [arguments subarrayWithRange:NSMakeRange(1, arguments.count - 1)] : @[];
  if ([command isEqualToString:@"tools"] && rest.count == 0) {
    return [self _listTools];
  }
  if ([command isEqualToString:@"call"] && (rest.count == 1 || rest.count == 2)) {
    return [self _callTool:rest[0] argumentsString:rest.count == 2 ? rest[1] : nil];
  }
  if ([command isEqualToString:@"send"] && rest.count == 1) {
    return [self _sendMessage:rest[0]];
  }
  if ([command isEqualToString:@"run"] && rest.count == 1) {
    return [self _runFile:rest[0]];
  }
  const BOOL askedForHelp =
    [command isEqualToString:@"help"] || [command isEqualToString:@"--help"] || [command isEqualToString:@"-h"];
  DESafeCallBlock(askedForHelp ? _output : _error, kDEMCPBridgeCommandLineUsage);
  return askedForHelp ? 0 : 2;
}

#pragma mark - Commands

- (int)_listTools
{
  NSDictionary<NSString *, id> *const response = [self _responseForRequest:@{@"method" : @"tools/list"}];
  NSArray *const tools = DESafeArray(DESafeDictionary(response[@"result"])[@"tools"]);
  if (!tools) {
    DESafeCallBlock(_error, _prettyJSON(response ?: @{@"error" : @"No response"}));
    return 1;
  }
  for (id item in tools) {
    NSDictionary<NSString *, id> *const tool = DESafeDictionary(item);
    DESafeCallBlock(_output,
                    [NSString stringWithFormat:@"%@\n  %@\n  input: %@\n",
                                               DESafeString(tool[@"name"]),
                                               DESafeString(tool[@"description"]),
                                               _prettyJSON(DESafeDictionary(tool[@"inputSchema"]) ?: @{})]);
  }
  return 0;
}

- (int)_callTool:(NSString *)toolName argumentsString:(nullable NSString *)argumentsString
{
  NSDictionary<NSString *, id> *arguments = @{};
  if (argumentsString) {
    NSError *error = nil;
    id const parsed =
      [NSJSONSerialization JSONObjectWithData:[argumentsString dataUsingEncoding:NSUTF8StringEncoding] ?: [NSData data]
                                      options:NSJSONReadingFragmentsAllowed
                                        error:&error];
    if (!parsed) {
      DESafeCallBlock(
        _error,
        [NSString stringWithFormat:@"Invalid JSON arguments: %@\n  %@", _JSONErrorDescription(error), argumentsString]);
      return 2;
    }
    arguments = DESafeDictionary(parsed);
    if (!arguments) {
      DESafeCallBlock(_error,
                      [NSString stringWithFormat:@"The arguments must be a JSON object ({...}): %@", argumentsString]);
      return 2;
    }
  }
  return [self _printToolResult:[self _responseForRequest:@{
                 @"method" : @"tools/call",
                 @"params" : @ {@"name" : toolName, @"arguments" : arguments}
               }]];
}

- (int)_sendMessage:(NSString *)message
{
  NSData *const messageData = [message dataUsingEncoding:NSUTF8StringEncoding] ?: [NSData data];
  NSData *const response = [_router responseForMessage:messageData];
  if (!response) {
    DESafeCallBlock(_output, @"(notification: no response)");
    return 0;
  }
  NSString *const text = [[NSString alloc] initWithData:response encoding:NSUTF8StringEncoding] ?: @"";
  id const parsed = _parsedJSON(text);
  DESafeCallBlock(_output, parsed ? _prettyJSON(parsed) : text);
  return DESafeDictionary(parsed)[@"error"] ? 1 : 0;
}

- (int)_runFile:(NSString *)path
{
  NSString *contents = nil;
  if ([path isEqualToString:@"-"]) {
    contents = [[NSString alloc] initWithData:[NSFileHandle.fileHandleWithStandardInput readDataToEndOfFile]
                                     encoding:NSUTF8StringEncoding];
    if (!contents) {
      DESafeCallBlock(_error, @"Unable to read standard input: it is not UTF-8 text.");
      return 2;
    }
  } else {
    NSError *error = nil;
    contents = [NSString stringWithContentsOfFile:path encoding:NSUTF8StringEncoding error:&error];
    if (!contents) {
      DESafeCallBlock(
        _error,
        [NSString stringWithFormat:@"Unable to read %@: %@", path, error.localizedDescription ?: @"unknown error"]);
      return 2;
    }
  }
  int status = 0;
  for (NSString *rawLine in [contents componentsSeparatedByCharactersInSet:NSCharacterSet.newlineCharacterSet]) {
    NSString *const line = [rawLine stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceCharacterSet];
    if (line.length == 0 || [line hasPrefix:@"#"]) {
      continue;
    }
    DESafeCallBlock(_output, [NSString stringWithFormat:@"> %@", line]);
    int lineStatus = 0;
    if ([line hasPrefix:@"{"]) {
      lineStatus = [self _sendMessage:line];
    } else {
      const NSRange space = [line rangeOfCharacterFromSet:NSCharacterSet.whitespaceCharacterSet];
      lineStatus = space.location == NSNotFound
        ? [self _callTool:line argumentsString:nil]
        : [self _callTool:[line substringToIndex:space.location]
            argumentsString:[[line substringFromIndex:space.location]
                              stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceCharacterSet]];
    }
    status = status ?: lineStatus;
    DESafeCallBlock(_output, @"");
  }
  return status;
}

#pragma mark - Private

- (nullable NSDictionary<NSString *, id> *)_responseForRequest:(NSDictionary<NSString *, id> *)request
{
  NSMutableDictionary<NSString *, id> *const message = [request mutableCopy];
  message[@"jsonrpc"] = @"2.0";
  message[@"id"] = @(_nextRequestID++);
  NSData *const messageData = [NSJSONSerialization dataWithJSONObject:message options:0 error:nil] ?: [NSData data];
  NSData *const response = [_router responseForMessage:messageData];
  return response ? DESafeDictionary([NSJSONSerialization JSONObjectWithData:response options:0 error:nil]) : nil;
}

/// The tool's text content, pretty-printed when it is JSON. Errors go to the error writer.
- (int)_printToolResult:(nullable NSDictionary<NSString *, id> *)response
{
  NSDictionary<NSString *, id> *const result = DESafeDictionary(response[@"result"]);
  if (!result) {
    DESafeCallBlock(_error, _prettyJSON(response ?: @{@"error" : @"No response"}));
    return 1;
  }
  NSArray<NSString *> *const texts = [DESafeArray(result[@"content"]) ?: @[] map:^id _Nullable(id content) {
    NSString *const text = DESafeString(DESafeDictionary(content)[@"text"]);
    id const parsed = text ? _parsedJSON(text) : nil;
    return parsed ? _prettyJSON(parsed) : text;
  }];
  NSString *const output = [texts componentsJoinedByString:@"\n"];
  if (DESafeNumber(result[@"isError"]).boolValue) {
    DESafeCallBlock(_error, output);
    return 1;
  }
  DESafeCallBlock(_output, output);
  return 0;
}

@end

NS_ASSUME_NONNULL_END
