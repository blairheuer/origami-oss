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

#import "DEMCPDebugCommand.h"

#import <DebugCore/DDebugCommandDefinition.h>
#import <DebugCore/DDebugConsoleOutput.h>
#import <DebugCore/DDebugExecutionContext.h>
#import <EditorLib/DEDocumentController.h>
#import <EditorLib/DEDocumentRegistry.h>
#import <EditorMCP/DEMCPServerController.h>
#import <MCPServer/DEMCPRequestHandler.h>
#import <Utils/DESafeAccess.h>
#import <Utils/NSArray+DAdditions.h>

NS_ASSUME_NONNULL_BEGIN

static NSString *const kDEMCPDebugCommandUsage =
  @"mcp tools | mcp <tool> [<json arguments>] | mcp send <json-rpc message>";

static NSString *_JSONString(id object, BOOL pretty)
{
  const NSJSONWritingOptions options = (pretty ? NSJSONWritingPrettyPrinted : 0) | NSJSONWritingSortedKeys |
    NSJSONWritingWithoutEscapingSlashes | NSJSONWritingFragmentsAllowed;
  NSData *const data = [NSJSONSerialization dataWithJSONObject:object options:options error:nil];
  NSString *const string = data ? [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding] : nil;
  return string ?: [object description];
}

static id _Nullable _parsedJSON(NSString *string)
{
  NSData *const data = [string dataUsingEncoding:NSUTF8StringEncoding];
  return data ? [NSJSONSerialization JSONObjectWithData:data options:NSJSONReadingFragmentsAllowed error:nil] : nil;
}

static void _printToolResult(NSData *_Nullable response, id<DDebugConsoleOutput> output)
{
  NSData *const data = response;
  NSDictionary<NSString *, id> *const message =
    data ? DESafeDictionary([NSJSONSerialization JSONObjectWithData:data options:0 error:nil]) : nil;
  NSDictionary<NSString *, id> *const result = DESafeDictionary(message[@"result"]);
  if (!result) {
    [output writeError:@"No result."];
    return;
  }
  const BOOL isError = [DESafeNumber(result[@"isError"]) boolValue];
  for (NSString *text in [DESafeArray(result[@"content"]) ?: @[] map:^id _Nullable(id content) {
         return DESafeString(DESafeDictionary(content)[@"text"]);
       }]) {
    id const parsed = _parsedJSON(text);
    NSString *const printed = parsed ? _JSONString(parsed, YES) : text;
    if (isError) {
      [output writeError:@"%@", printed];
    } else {
      [output writeLine:printed];
    }
  }
}

static void _printRawResponse(NSData *_Nullable response, id<DDebugConsoleOutput> output)
{
  NSData *const data = response;
  if (!data) {
    [output writeInfo:@"(notification: no response)"];
    return;
  }
  NSString *const text = [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding] ?: @"";
  id const parsed = _parsedJSON(text);
  [output writeLine:parsed ? _JSONString(parsed, YES) : text];
}

@implementation DEMCPDebugCommand {
  DEMCPRequestHandler *_requestHandler;
  NSInteger _nextRequestID;
  // Whether a call is waiting for its answer; tools may answer after this command's first run loop tick.
  BOOL _waitingForResponse;
}

+ (DDebugCommandDefinition *)commandDefinition
{
  return [DDebugCommandDefinition
    definitionWithInvocationCommand:@"mcp"
                               type:DDebugCommandTypeDocument
                        description:
                          [NSString stringWithFormat:
                                      @"Calls the MCP tools in-process and prints the JSON: %@. "
                                      @"A tool that takes a document gets this window's unless the arguments name one.",
                                      kDEMCPDebugCommandUsage]];
}

- (DDebugCommandAction)runWithContext:(id<DDebugExecutionContext>)context output:(id<DDebugConsoleOutput>)output
{
  DEDocumentController *const documentController =
    DESafeCastToClass(NSDocumentController.sharedDocumentController, DEDocumentController);
  if (!documentController) {
    [output writeError:@"No Origami document controller."];
    return DDebugCommandActionTerminate;
  }
  _requestHandler = [DEMCPServerController newRequestHandlerWithDocumentController:documentController];
  _nextRequestID = 1;

  NSString *const arguments = [[[context readRawArguments] ?: @[] componentsJoinedByString:@" "]
    stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
  const NSRange space = [arguments rangeOfCharacterFromSet:NSCharacterSet.whitespaceCharacterSet];
  NSString *const command = space.location == NSNotFound ? arguments : [arguments substringToIndex:space.location];
  NSString *const rest = space.location == NSNotFound
    ? @""
    : [[arguments substringFromIndex:space.location]
        stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceCharacterSet];

  NSDocument *const currentDocument = context.currentDocument;
  NSString *const documentIdentifier =
    currentDocument ? [documentController.documentRegistry sessionIdentifierForDocument:currentDocument] : nil;

  if (command.length == 0 || [command isEqualToString:@"help"]) {
    [output writeInfo:@"Usage: %@", kDEMCPDebugCommandUsage];
    [output writeInfo:@"This window's document: %@", documentIdentifier ?: @"none"];
    NSArray<NSString *> *const toolNames = [[self _tools] map:^id _Nullable(id tool) {
      return DESafeString(DESafeDictionary(tool)[@"name"]);
    }];
    [output writeInfo:@"Tools: %@", [toolNames componentsJoinedByString:@", "]];
  } else if ([command isEqualToString:@"tools"]) {
    for (id item in [self _tools]) {
      NSDictionary<NSString *, id> *const tool = DESafeDictionary(item);
      [output writeSuccess:@"%@", DESafeString(tool[@"name"])];
      [output writeLine:DESafeString(tool[@"description"]) ?: @""];
      [output writeLine:_JSONString(DESafeDictionary(tool[@"inputSchema"]) ?: @{}, YES)];
      [output writeNewLine];
    }
  } else if ([command isEqualToString:@"send"]) {
    [self _sendMessage:rest output:output];
  } else {
    [self _callTool:command argumentsString:rest documentIdentifier:documentIdentifier output:output];
  }
  return _waitingForResponse ? DDebugCommandActionContinue : DDebugCommandActionTerminate;
}

- (DDebugCommandAction)tickWithContext:(id<DDebugExecutionContext>)context output:(id<DDebugConsoleOutput>)output
{
  return _waitingForResponse ? DDebugCommandActionContinue : DDebugCommandActionTerminate;
}

- (void)terminateWithReason:(DDebugCommandTerminateReason)reason
                    context:(id<DDebugExecutionContext>)context
                     output:(id<DDebugConsoleOutput>)output
{
  _waitingForResponse = NO;
}

#pragma mark - Private

- (NSArray<NSDictionary<NSString *, id> *> *)_tools
{
  return [_requestHandler toolDefinitions];
}

- (void)_callTool:(NSString *)toolName
     argumentsString:(NSString *)argumentsString
  documentIdentifier:(nullable NSString *)documentIdentifier
              output:(id<DDebugConsoleOutput>)output
{
  NSMutableDictionary<NSString *, id> *arguments = [NSMutableDictionary dictionary];
  if (argumentsString.length > 0) {
    NSError *error = nil;
    id const parsed =
      [NSJSONSerialization JSONObjectWithData:[argumentsString dataUsingEncoding:NSUTF8StringEncoding] ?: [NSData data]
                                      options:NSJSONReadingFragmentsAllowed
                                        error:&error];
    if (!parsed) {
      // The parser's own explanation says where the JSON is wrong ("Unexpected character … around line 1, column 3.").
      [output writeError:@"Invalid JSON arguments: %@",
                         DESafeString(error.userInfo[NSDebugDescriptionErrorKey]) ?: error.localizedDescription];
      return;
    }
    arguments = [DESafeDictionary(parsed) mutableCopy];
    if (!arguments) {
      [output writeError:@"The arguments must be a JSON object ({...}): %@", argumentsString];
      return;
    }
  }
  NSDictionary<NSString *, id> *const tool =
    DESafeDictionary([[self _tools] de_firstObjectPassingTest:^BOOL(id item, NSUInteger idx, BOOL *stop) {
      return [DESafeString(DESafeDictionary(item)[@"name"]) isEqualToString:toolName];
    }]);
  if (!tool) {
    [output writeError:@"Unknown tool: %@. Type `mcp tools` for the tools.", toolName];
    return;
  }
  if (!arguments[@"document"] && documentIdentifier &&
      DESafeDictionary(DESafeDictionary(tool[@"inputSchema"])[@"properties"])[@"document"]) {
    arguments[@"document"] = documentIdentifier;
  }

  NSDictionary<NSString *, id> *const params = @{@"name" : toolName, @"arguments" : arguments};
  NSDictionary<NSString *, id> *const request = @{@"method" : @"tools/call", @"params" : params};
  [output writeCommand:@"%@", _JSONString(params, NO)];
  [self _send:[self _messageForRequest:request]
       output:output
      printer:^(NSData *_Nullable response, id<DDebugConsoleOutput> responseOutput) {
        _printToolResult(response, responseOutput);
      }];
}

- (void)_sendMessage:(NSString *)message output:(id<DDebugConsoleOutput>)output
{
  [self _send:[message dataUsingEncoding:NSUTF8StringEncoding] ?: [NSData data]
       output:output
      printer:^(NSData *_Nullable response, id<DDebugConsoleOutput> responseOutput) {
        _printRawResponse(response, responseOutput);
      }];
}

- (NSData *)_messageForRequest:(NSDictionary<NSString *, id> *)request
{
  NSMutableDictionary<NSString *, id> *const message = [request mutableCopy];
  message[@"jsonrpc"] = @"2.0";
  message[@"id"] = @(_nextRequestID++);
  return [NSJSONSerialization dataWithJSONObject:message options:0 error:nil] ?: [NSData data];
}

/// Sends one message and prints its answer with `printer` when it comes, keeping the command running until then.
- (void)_send:(NSData *)message
       output:(id<DDebugConsoleOutput>)output
      printer:(void (^)(NSData *_Nullable response, id<DDebugConsoleOutput> output))printer
{
  _waitingForResponse = YES;
  auto __weak weakSelf = self;
  [_requestHandler handleMessage:message
                      completion:^(NSData *_Nullable response) {
                        [weakSelf _didReceiveResponse:response output:output printer:printer];
                      }];
}

- (void)_didReceiveResponse:(nullable NSData *)response
                     output:(id<DDebugConsoleOutput>)output
                    printer:(void (^)(NSData *_Nullable response, id<DDebugConsoleOutput> output))printer
{
  // Terminated (ctrl+c) before the answer came: the console has moved on.
  if (!_waitingForResponse) {
    return;
  }
  printer(response, output);
  _waitingForResponse = NO;
}

@end

NS_ASSUME_NONNULL_END
