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

#import "DEMCPBridgeRouter.h"

#import <Utils/DESafeAccess.h>

static NSString *const kDEMCPBridgeListDocumentsTool = @"list_documents";
static NSString *const kDEMCPBridgeNotRunningMessage =
  @"Origami Studio is not running, or its MCP server is turned off in Settings > AI. Open Origami Studio, then call "
  @"list_documents again.";

static const NSInteger kDEMCPBridgeParseError = -32700;
static const NSInteger kDEMCPBridgeMethodNotFound = -32601;

static const NSJSONWritingOptions kDEMCPBridgeJSONWritingOptions =
  NSJSONWritingSortedKeys | NSJSONWritingWithoutEscapingSlashes;

NS_ASSUME_NONNULL_BEGIN

static NSData *_serialized(id object)
{
  return [NSJSONSerialization dataWithJSONObject:object options:kDEMCPBridgeJSONWritingOptions error:nil]
    ?: [NSData data];
}

static NSDictionary<NSString *, id> *_Nullable _parsed(NSData *_Nullable data)
{
  NSData *const checkedData = data;
  if (!checkedData) {
    return nil;
  }
  return DESafeDictionary([NSJSONSerialization JSONObjectWithData:checkedData options:0 error:nil]);
}

static NSData *_resultResponse(id requestID, NSDictionary<NSString *, id> *result)
{
  return _serialized(@ {@"jsonrpc" : @"2.0", @"id" : requestID, @"result" : result});
}

static NSData *_errorResponse(id requestID, NSInteger code, NSString *message)
{
  return _serialized(@{@"jsonrpc" : @"2.0", @"id" : requestID, @"error" : @ {@"code" : @(code), @"message" : message}});
}

static NSDictionary<NSString *, id> *_toolResult(NSString *text, BOOL isError)
{
  return @{@"content" : @[ @ {@"type" : @"text", @"text" : text} ], @"isError" : @(isError)};
}

/// The JSON a successful tool result carries in its text content.
static id _Nullable _toolResultJSON(NSDictionary<NSString *, id> *_Nullable response)
{
  NSDictionary<NSString *, id> *const result = DESafeDictionary(response[@"result"]);
  if (!result || DESafeNumber(result[@"isError"]).boolValue) {
    return nil;
  }
  NSString *const text = DESafeString(DESafeDictionary(DESafeArray(result[@"content"]).firstObject)[@"text"]);
  NSData *const data = [text dataUsingEncoding:NSUTF8StringEncoding];
  return data ? [NSJSONSerialization JSONObjectWithData:data options:0 error:nil] : nil;
}

/// What the router knows about an instance it has initialized.
D_FINAL_CLASS
@interface DEMCPBridgeInstanceState : NSObject
D_INIT_AND_NEW_UNAVAILABLE
- (instancetype)initWithInstance:(id<DEMCPBridgeInstance>)instance
                initializeResult:(NSDictionary<NSString *, id> *)initializeResult NS_DESIGNATED_INITIALIZER;
@property (nonatomic, readonly, strong) id<DEMCPBridgeInstance> instance;
@property (nonatomic, readonly, copy) NSDictionary<NSString *, id> *initializeResult;
/// The app version from its `serverInfo`.
@property (nonatomic, readonly, copy) NSString *version;
@end

@implementation DEMCPBridgeInstanceState

- (instancetype)initWithInstance:(id<DEMCPBridgeInstance>)instance
                initializeResult:(NSDictionary<NSString *, id> *)initializeResult
{
  self = [super init];
  if (self) {
    _instance = instance;
    _initializeResult = [initializeResult copy];
    _version = [DESafeString(DESafeDictionary(initializeResult[@"serverInfo"])[@"version"]) ?: @"0" copy];
  }
  return self;
}

@end

@implementation DEMCPBridgeRouter {
  id<DEMCPBridgeInstanceProvider> _instanceProvider;
  NSDictionary<NSString *, id> *_clientInitializeParams;
  NSMapTable<id<DEMCPBridgeInstance>, DEMCPBridgeInstanceState *> *_states;
  NSMutableDictionary<NSString *, id<DEMCPBridgeInstance>> *_instancesByDocument;
  NSUInteger _nextRequestNumber;
}

- (instancetype)initWithInstanceProvider:(id<DEMCPBridgeInstanceProvider>)instanceProvider
{
  self = [super init];
  if (self) {
    _instanceProvider = instanceProvider;
    _clientInitializeParams = @{
      @"protocolVersion" : @"2025-06-18",
      @"capabilities" : @ {},
      @"clientInfo" : @ {@"name" : @"origami-mcp", @"version" : @"1"},
    };
    _states = [NSMapTable strongToStrongObjectsMapTable];
    _instancesByDocument = [NSMutableDictionary dictionary];
  }
  return self;
}

- (nullable NSData *)responseForMessage:(NSData *)message
{
  NSDictionary<NSString *, id> *const request = _parsed(message);
  if (!request) {
    return _errorResponse([NSNull null], kDEMCPBridgeParseError, @"Parse error");
  }
  id const requestID = request[@"id"];
  if (!requestID) {
    // Notifications (initialized, cancelled) need nothing from the instances, which get their own.
    return nil;
  }
  NSString *const method = DESafeString(request[@"method"]) ?: @"";
  NSDictionary<NSString *, id> *const params = DESafeDictionary(request[@"params"]) ?: @{};

  if ([method isEqualToString:@"initialize"]) {
    return [self _initializeResponseForParams:params requestID:requestID];
  }
  if ([method isEqualToString:@"ping"]) {
    return _resultResponse(requestID, @{});
  }
  if ([method isEqualToString:@"tools/call"]) {
    NSString *const toolName = DESafeString(params[@"name"]);
    if ([toolName isEqualToString:kDEMCPBridgeListDocumentsTool]) {
      return [self _listDocumentsResponseForRequestID:requestID];
    }
    NSString *const document = DESafeString(DESafeDictionary(params[@"arguments"])[@"document"]);
    if (document) {
      return [self _responseForMessage:message requestID:requestID document:document];
    }
  }
  return [self _newestInstanceResponseForMessage:message method:method requestID:requestID];
}

#pragma mark - Private

- (NSData *)_initializeResponseForParams:(NSDictionary<NSString *, id> *)params requestID:(id)requestID
{
  _clientInitializeParams = [params copy];
  if (DEMCPBridgeInstanceState *const newest = [self _currentStates].firstObject) {
    return _resultResponse(requestID, newest.initializeResult);
  }
  return _resultResponse(requestID, @{
    @"protocolVersion" : DESafeString(params[@"protocolVersion"]) ?: @"2025-06-18",
    @"capabilities" : @ {@"tools" : @ {@"listChanged" : @NO}},
    @"serverInfo" : @ {@"name" : @"origami-mcp", @"version" : @"1"},
    @"instructions" : kDEMCPBridgeNotRunningMessage,
  });
}

- (NSData *)_listDocumentsResponseForRequestID:(id)requestID
{
  NSArray<DEMCPBridgeInstanceState *> *const states = [self _currentStates];
  if (states.count == 0) {
    return _resultResponse(requestID, _toolResult(kDEMCPBridgeNotRunningMessage, YES));
  }
  NSData *const documents = _serialized(@{@"documents" : [self _documentsOfStates:states]});
  NSString *const text =
    [[NSString alloc] initWithData:documents encoding:NSUTF8StringEncoding] ?: @"{\"documents\":[]}";
  return _resultResponse(requestID, _toolResult(text, NO));
}

/// Asks every instance for its documents and remembers which instance owns each one.
- (NSArray<NSDictionary<NSString *, id> *> *)_documentsOfStates:(NSArray<DEMCPBridgeInstanceState *> *)states
{
  [_instancesByDocument removeAllObjects];
  NSMutableArray<NSDictionary<NSString *, id> *> *const documents = [NSMutableArray array];
  for (DEMCPBridgeInstanceState *state in states) {
    NSDictionary<NSString *, id> *const request = @{
      @"jsonrpc" : @"2.0",
      @"id" : [self _nextBridgeRequestID],
      @"method" : @"tools/call",
      @"params" : @ {@"name" : kDEMCPBridgeListDocumentsTool, @"arguments" : @ {}},
    };
    NSData *const response = [state.instance responseForRequest:_serialized(request)];
    if (!response) {
      [self _forgetInstance:state.instance];
      continue;
    }
    for (id document in DESafeArray(DESafeDictionary(_toolResultJSON(_parsed(response)))[@"documents"])) {
      NSString *const identifier = DESafeString(DESafeDictionary(document)[@"document"]);
      if (identifier) {
        _instancesByDocument[identifier] = state.instance;
        [documents addObject:document];
      }
    }
  }
  return documents;
}

- (NSData *)_responseForMessage:(NSData *)message requestID:(id)requestID document:(NSString *)document
{
  id<DEMCPBridgeInstance> instance = _instancesByDocument[document];
  if (!instance) {
    [self _documentsOfStates:[self _currentStates]];
    instance = _instancesByDocument[document];
  }
  if (!instance) {
    NSString *const text =
      [NSString stringWithFormat:@"Unknown document: %@. Call list_documents for the open documents.", document];
    return _resultResponse(requestID, _toolResult(text, YES));
  }
  if (NSData *const response = [instance responseForRequest:message]) {
    return response;
  }
  [self _forgetInstance:instance];
  NSString *const text =
    [NSString stringWithFormat:@"The Origami Studio that had document %@ quit. Call list_documents again.", document];
  return _resultResponse(requestID, _toolResult(text, YES));
}

- (NSData *)_newestInstanceResponseForMessage:(NSData *)message method:(NSString *)method requestID:(id)requestID
{
  for (DEMCPBridgeInstanceState *state in [self _currentStates]) {
    if (NSData *const response = [state.instance responseForRequest:message]) {
      return response;
    }
    [self _forgetInstance:state.instance];
  }
  if ([method isEqualToString:@"tools/list"]) {
    return _resultResponse(requestID, @{
      @"tools" : @[ @{
        @"name" : kDEMCPBridgeListDocumentsTool,
        @"description" : @"Lists the documents open in Origami Studio.",
        @"inputSchema" : @ {@"type" : @"object", @"properties" : @ {}},
      } ]
    });
  }
  if ([method isEqualToString:@"tools/call"]) {
    return _resultResponse(requestID, _toolResult(kDEMCPBridgeNotRunningMessage, YES));
  }
  return _errorResponse(
    requestID, kDEMCPBridgeMethodNotFound, [NSString stringWithFormat:@"Method not found: %@", method]);
}

/// The initialized running instances, newest version first (most recently launched first among equal versions).
- (NSArray<DEMCPBridgeInstanceState *> *)_currentStates
{
  NSMutableArray<DEMCPBridgeInstanceState *> *const states = [NSMutableArray array];
  NSMapTable<id<DEMCPBridgeInstance>, DEMCPBridgeInstanceState *> *const currentStates =
    [NSMapTable strongToStrongObjectsMapTable];
  for (id<DEMCPBridgeInstance> instance in [_instanceProvider currentInstances]) {
    DEMCPBridgeInstanceState *const state =
      [_states objectForKey:instance] ?: [self _initializedStateForInstance:instance];
    if (state) {
      [states addObject:state];
      [currentStates setObject:state forKey:instance];
    }
  }
  _states = currentStates;
  return [states sortedArrayWithOptions:NSSortStable
                        usingComparator:^NSComparisonResult(DEMCPBridgeInstanceState *a, DEMCPBridgeInstanceState *b) {
                          return [b.version compare:a.version options:NSNumericSearch];
                        }];
}

- (nullable DEMCPBridgeInstanceState *)_initializedStateForInstance:(id<DEMCPBridgeInstance>)instance
{
  NSDictionary<NSString *, id> *const request = @{
    @"jsonrpc" : @"2.0",
    @"id" : [self _nextBridgeRequestID],
    @"method" : @"initialize",
    @"params" : _clientInitializeParams,
  };
  NSDictionary<NSString *, id> *const result =
    DESafeDictionary(_parsed([instance responseForRequest:_serialized(request)])[@"result"]);
  if (!result ||
      ![instance sendNotification:_serialized(@{@"jsonrpc" : @"2.0", @"method" : @"notifications/initialized"})]) {
    [_instanceProvider invalidateInstance:instance];
    return nil;
  }
  return [[DEMCPBridgeInstanceState alloc] initWithInstance:instance initializeResult:result];
}

- (void)_forgetInstance:(id<DEMCPBridgeInstance>)instance
{
  [_states removeObjectForKey:instance];
  [_instancesByDocument removeObjectsForKeys:[_instancesByDocument allKeysForObject:instance]];
  [_instanceProvider invalidateInstance:instance];
}

- (NSString *)_nextBridgeRequestID
{
  _nextRequestNumber++;
  return [NSString stringWithFormat:@"origami-mcp-%lu", static_cast<unsigned long>(_nextRequestNumber)];
}

@end

NS_ASSUME_NONNULL_END
