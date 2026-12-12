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

#import "DEMCPRequestHandler.h"

#import <DEReportObjC/DEReportObjC.h>
#import <MCPServer/DEMCPToolResult.h>
#import <Utils/DESafeAccess.h>
#import <Utils/NSArray+DAdditions.h>

// JSON-RPC 2.0 error codes.
static const NSInteger kDEMCPParseError = -32700;
static const NSInteger kDEMCPInvalidRequest = -32600;
static const NSInteger kDEMCPMethodNotFound = -32601;
static const NSInteger kDEMCPInvalidParams = -32602;
static const NSInteger kDEMCPInternalError = -32603;

static const NSJSONWritingOptions kDEMCPJSONWritingOptions =
  NSJSONWritingSortedKeys | NSJSONWritingWithoutEscapingSlashes;

NS_ASSUME_NONNULL_BEGIN

static BOOL _isValidRequestID(id _Nullable requestID)
{
  return DESafeCastToClass(requestID, NSString) != nil || DESafeCastToClass(requestID, NSNumber) != nil;
}

static NSDictionary<NSString *, id> *_resultResponse(id requestID, NSDictionary<NSString *, id> *result)
{
  return @ {@"jsonrpc" : @"2.0", @"id" : requestID, @"result" : result};
}

static NSDictionary<NSString *, id> *_errorResponse(id requestID, NSInteger code, NSString *message)
{
  return @{@"jsonrpc" : @"2.0", @"id" : requestID, @"error" : @ {@"code" : @(code), @"message" : message}};
}

static NSDictionary<NSString *, id> *_toolCallResult(NSString *text, NSData *_Nullable PNGImage, BOOL isError)
{
  NSDictionary<NSString *, id> *const textContent = @ {@"type" : @"text", @"text" : text};
  if (NSData *const image = PNGImage) {
    NSDictionary<NSString *, id> *const imageContent = @ {
      @"type" : @"image",
      @"data" : [image base64EncodedStringWithOptions:0],
      @"mimeType" : @"image/png",
    };
    return @{@"content" : @[ textContent, imageContent ], @"isError" : @(isError)};
  }
  return @{@"content" : @[ textContent ], @"isError" : @(isError)};
}

static NSString *_Nullable _JSONStringForObject(id object)
{
  if (![NSJSONSerialization isValidJSONObject:object]) {
    DECReportMustFix(@"MCP tool result is not a valid JSON object: %@", object);
    return nil;
  }
  NSData *const data = [NSJSONSerialization dataWithJSONObject:object options:kDEMCPJSONWritingOptions error:nil];
  return data ? [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding] : nil;
}

static NSData *_serializedResponse(NSDictionary<NSString *, id> *response)
{
  NSData *const data = [NSJSONSerialization dataWithJSONObject:response options:kDEMCPJSONWritingOptions error:nil];
  DECReportMustFixIfNil(data, @"Unable to serialize MCP response");
  return data ?: [NSData data];
}

static NSDictionary<NSString *, id> *_toolCallResponse(id requestID, NSString *toolName, DEMCPToolResult *result)
{
  return [result
    mapSuccess:^id(id JSONObject) {
      NSString *const text = _JSONStringForObject(JSONObject);
      return text ? _resultResponse(requestID, _toolCallResult(text, result.PNGImage, NO))
                  : _errorResponse(requestID,
                                   kDEMCPInternalError,
                                   [NSString stringWithFormat:@"Tool %@ returned an invalid result", toolName]);
    }
    error:^id(NSString *message) {
      return _resultResponse(requestID, _toolCallResult(message, nil, YES));
    }];
}

@implementation DEMCPRequestHandler {
  NSString *_serverName;
  NSString *_serverVersion;
  NSString *_instructions;
  NSArray<id<DEMCPTool>> *_tools;
  NSDictionary<NSString *, id<DEMCPTool>> *_toolsByName;
}

- (instancetype)initWithServerName:(NSString *)serverName
                     serverVersion:(NSString *)serverVersion
                      instructions:(NSString *)instructions
                             tools:(NSArray<id<DEMCPTool>> *)tools
{
  self = [super init];
  if (self) {
    _serverName = [serverName copy];
    _serverVersion = [serverVersion copy];
    _instructions = [instructions copy];
    _tools = [tools copy];
    NSMutableDictionary<NSString *, id<DEMCPTool>> *toolsByName =
      [NSMutableDictionary dictionaryWithCapacity:tools.count];
    for (id<DEMCPTool> tool in tools) {
      DEReportMustFixIf(toolsByName[tool.name] != nil, @"Two MCP tools are named %@", tool.name);
      toolsByName[tool.name] = tool;
    }
    _toolsByName = [toolsByName copy];
  }
  return self;
}

+ (NSArray<NSString *> *)supportedProtocolVersions
{
  return @[ @"2025-11-25", @"2025-06-18", @"2025-03-26", @"2024-11-05" ];
}

- (void)handleMessage:(NSData *)message completion:(void (^)(NSData *_Nullable response))completion
{
  DEReportMustFixIfNotMainThread();

  id object = [NSJSONSerialization JSONObjectWithData:message options:0 error:nil];
  if (!object) {
    DESafeCallBlock(completion, _serializedResponse(_errorResponse([NSNull null], kDEMCPParseError, @"Parse error")));
    return;
  }
  NSDictionary<NSString *, id> *request = DESafeDictionary(object);
  id requestID = request[@"id"];
  if (request && !requestID) {
    // A notification: nothing in this server needs to react to one (initialized, cancelled), and none is answered.
    DESafeCallBlock(completion, nil);
    return;
  }
  NSString *method = DESafeString(request[@"method"]);
  if (!request || !method || ![DESafeString(request[@"jsonrpc"]) isEqualToString:@"2.0"] ||
      !_isValidRequestID(requestID)) {
    id responseID = _isValidRequestID(requestID) ? requestID : [NSNull null];
    DESafeCallBlock(completion,
                    _serializedResponse(_errorResponse(responseID, kDEMCPInvalidRequest, @"Invalid request")));
    return;
  }
  NSDictionary<NSString *, id> *params = DESafeDictionary(request[@"params"]) ?: @{};
  if ([method isEqualToString:@"tools/call"]) {
    [self _callToolWithParams:params requestID:requestID completion:completion];
    return;
  }
  DESafeCallBlock(completion, _serializedResponse([self _responseForMethod:method params:params requestID:requestID]));
}

- (NSArray<NSDictionary<NSString *, id> *> *)toolDefinitions
{
  return [_tools map:^id(id<DEMCPTool> tool) {
    return @ {@"name" : tool.name, @"description" : tool.toolDescription, @"inputSchema" : tool.inputSchema};
  }];
}

#pragma mark - Private

- (NSDictionary<NSString *, id> *)_responseForMethod:(NSString *)method
                                              params:(NSDictionary<NSString *, id> *)params
                                           requestID:(id)requestID
{
  if ([method isEqualToString:@"initialize"]) {
    return _resultResponse(requestID, [self _initializeResultForParams:params]);
  }
  if ([method isEqualToString:@"ping"]) {
    return _resultResponse(requestID, @{});
  }
  if ([method isEqualToString:@"tools/list"]) {
    return _resultResponse(requestID, @{@"tools" : [self toolDefinitions]});
  }
  return _errorResponse(requestID, kDEMCPMethodNotFound, [NSString stringWithFormat:@"Method not found: %@", method]);
}

- (NSDictionary<NSString *, id> *)_initializeResultForParams:(NSDictionary<NSString *, id> *)params
{
  NSArray<NSString *> *const supportedVersions = [[self class] supportedProtocolVersions];
  NSString *const requestedVersion = DESafeString(params[@"protocolVersion"]);
  NSString *const protocolVersion =
    [supportedVersions containsObject:requestedVersion] ? requestedVersion : supportedVersions.firstObject;
  return @{
    @"protocolVersion" : protocolVersion,
    @"capabilities" : @ {@"tools" : @ {@"listChanged" : @NO}},
    @"serverInfo" : @ {@"name" : _serverName, @"version" : _serverVersion},
    @"instructions" : _instructions,
  };
}

- (void)_callToolWithParams:(NSDictionary<NSString *, id> *)params
                  requestID:(id)requestID
                 completion:(void (^)(NSData *_Nullable response))completion
{
  NSString *const name = DESafeString(params[@"name"]);
  id<DEMCPTool> tool = name ? _toolsByName[name] : nil;
  if (!tool) {
    DESafeCallBlock(
      completion,
      _serializedResponse(_errorResponse(
        requestID, kDEMCPInvalidParams, [NSString stringWithFormat:@"Unknown tool: %@", name ?: @"(none)"])));
    return;
  }
  NSString *const toolName = tool.name;
  NSDictionary<NSString *, id> *const arguments = DESafeDictionary(params[@"arguments"]) ?: @{};
  [tool resultForArguments:arguments
                completion:^(DEMCPToolResult *result) {
                  DECReportMustFixIfNotMainThread();
                  DESafeCallBlock(completion, _serializedResponse(_toolCallResponse(requestID, toolName, result)));
                }];
}

@end

NS_ASSUME_NONNULL_END
