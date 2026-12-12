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

#import <XCTest/XCTest.h>

#import <MCPBridgeCore/DEMCPBridgeRouter.h>

NS_ASSUME_NONNULL_BEGIN

static NSData *_JSONData(id object)
{
  return [NSJSONSerialization dataWithJSONObject:object options:0 error:nil];
}

static NSDictionary<NSString *, id> *_toolResponse(id requestID, NSString *text)
{
  return @{
    @"jsonrpc" : @"2.0",
    @"id" : requestID,
    @"result" : @ {@"content" : @[ @ {@"type" : @"text", @"text" : text} ], @"isError" : @NO}
  };
}

/// An Origami Studio that answers the way the app does, with fixed documents.
@interface DEMCPBridgeFakeInstance : NSObject <DEMCPBridgeInstance>
@property (nonatomic, copy) NSString *name;
@property (nonatomic, copy) NSString *version;
@property (nonatomic, copy) NSArray<NSString *> *documents;
@property (nonatomic, assign) BOOL running;
@property (nonatomic, strong) NSMutableArray<NSDictionary<NSString *, id> *> *requests;
@property (nonatomic, strong) NSMutableArray<NSDictionary<NSString *, id> *> *notifications;
@end

@implementation DEMCPBridgeFakeInstance

+ (instancetype)instanceNamed:(NSString *)name version:(NSString *)version documents:(NSArray<NSString *> *)documents
{
  DEMCPBridgeFakeInstance *const instance = [DEMCPBridgeFakeInstance new];
  instance.name = name;
  instance.version = version;
  instance.documents = documents;
  instance.running = YES;
  instance.requests = [NSMutableArray array];
  instance.notifications = [NSMutableArray array];
  return instance;
}

- (nullable NSData *)responseForRequest:(NSData *)requestData
{
  if (!self.running) {
    return nil;
  }
  NSDictionary<NSString *, id> *const request = [NSJSONSerialization JSONObjectWithData:requestData
                                                                                options:0
                                                                                  error:nil];
  [self.requests addObject:request];
  id const requestID = request[@"id"];
  NSString *const method = request[@"method"];
  if ([method isEqualToString:@"initialize"]) {
    return _JSONData(@{
      @"jsonrpc" : @"2.0",
      @"id" : requestID,
      @"result" : @ {
        @"protocolVersion" : request[@"params"][@"protocolVersion"],
        @"serverInfo" : @ {@"name" : self.name, @"version" : self.version},
      }
    });
  }
  if ([method isEqualToString:@"tools/call"] && [request[@"params"][@"name"] isEqualToString:@"list_documents"]) {
    NSMutableArray<NSDictionary<NSString *, id> *> *const documents = [NSMutableArray array];
    for (NSString *document in self.documents) {
      [documents addObject:@{@"document" : document, @"app" : @ {@"name" : self.name}}];
    }
    NSData *const text = _JSONData(@{@"documents" : documents});
    return _JSONData(_toolResponse(requestID, [[NSString alloc] initWithData:text encoding:NSUTF8StringEncoding]));
  }
  return _JSONData(_toolResponse(requestID, [NSString stringWithFormat:@"%@ handled %@", self.name, method]));
}

- (BOOL)sendNotification:(NSData *)notification
{
  [self.notifications addObject:[NSJSONSerialization JSONObjectWithData:notification options:0 error:nil]];
  return self.running;
}

@end

@interface DEMCPBridgeFakeInstanceProvider : NSObject <DEMCPBridgeInstanceProvider>
@property (nonatomic, copy) NSArray<DEMCPBridgeFakeInstance *> *instances;
@end

@implementation DEMCPBridgeFakeInstanceProvider

- (NSArray<id<DEMCPBridgeInstance>> *)currentInstances
{
  return self.instances ?: @[];
}

- (void)invalidateInstance:(id<DEMCPBridgeInstance>)instance
{
  NSMutableArray<DEMCPBridgeFakeInstance *> *const instances = [self.instances mutableCopy];
  [instances removeObject:instance];
  self.instances = instances;
}

@end

@interface DEMCPBridgeRouterTests : XCTestCase
@end

@implementation DEMCPBridgeRouterTests {
  DEMCPBridgeFakeInstanceProvider *_provider;
  DEMCPBridgeRouter *_router;
}

- (void)setUp
{
  [super setUp];
  _provider = [DEMCPBridgeFakeInstanceProvider new];
  _router = [[DEMCPBridgeRouter alloc] initWithInstanceProvider:_provider];
}

- (NSDictionary<NSString *, id> *)_responseForRequest:(NSDictionary<NSString *, id> *)request
{
  NSData *const response = [_router responseForMessage:_JSONData(request)];
  return response ? [NSJSONSerialization JSONObjectWithData:response options:0 error:nil] : @{};
}

- (NSDictionary<NSString *, id> *)_callTool:(NSString *)name arguments:(NSDictionary<NSString *, id> *)arguments
{
  return [self _responseForRequest:@{
    @"jsonrpc" : @"2.0",
    @"id" : @7,
    @"method" : @"tools/call",
    @"params" : @ {@"name" : name, @"arguments" : arguments},
  }];
}

- (NSDictionary<NSString *, id> *)_initialize
{
  return [self _responseForRequest:@{
    @"jsonrpc" : @"2.0",
    @"id" : @1,
    @"method" : @"initialize",
    @"params" :
      @ {@"protocolVersion" : @"2025-03-26", @"capabilities" : @ {}, @"clientInfo" : @ {@"name" : @"claude-code"}},
  }];
}

- (NSString *)_textOfToolResponse:(NSDictionary<NSString *, id> *)response
{
  return response[@"result"][@"content"][0][@"text"];
}

- (void)testWithoutRunningAppsInitializeStillSucceedsAndToolsExplainWhy
{
  NSDictionary *const initialize = [self _initialize];
  XCTAssertEqualObjects(initialize[@"result"][@"protocolVersion"], @"2025-03-26");
  XCTAssertTrue([initialize[@"result"][@"instructions"] containsString:@"not running"]);

  NSDictionary *const tools = [self _responseForRequest:@{@"jsonrpc" : @"2.0", @"id" : @2, @"method" : @"tools/list"}];
  XCTAssertEqualObjects([tools[@"result"][@"tools"] valueForKey:@"name"], @[ @"list_documents" ]);

  NSDictionary *const documents = [self _callTool:@"list_documents" arguments:@{}];
  XCTAssertEqualObjects(documents[@"result"][@"isError"], @YES);
  XCTAssertTrue([[self _textOfToolResponse:documents] containsString:@"not running"]);
}

- (void)testInitializeAnswersForTheNewestAppAndInitializesEveryAppOnce
{
  auto *const older = [DEMCPBridgeFakeInstance instanceNamed:@"Release" version:@"231.0" documents:@[]];
  auto *const newer = [DEMCPBridgeFakeInstance instanceNamed:@"Dev" version:@"233.0" documents:@[]];
  _provider.instances = @[ older, newer ];

  NSDictionary *const initialize = [self _initialize];
  XCTAssertEqualObjects(initialize[@"id"], @1);
  XCTAssertEqualObjects(initialize[@"result"][@"serverInfo"][@"version"], @"233.0");

  [self _callTool:@"list_documents" arguments:@{}];
  for (DEMCPBridgeFakeInstance *instance in @[ older, newer ]) {
    NSArray *const initializeRequests =
      [instance.requests filteredArrayUsingPredicate:[NSPredicate predicateWithFormat:@"method == 'initialize'"]];
    XCTAssertEqual(initializeRequests.count, 1u);
    XCTAssertEqualObjects(initializeRequests.firstObject[@"params"][@"clientInfo"][@"name"], @"claude-code");
    XCTAssertEqualObjects([instance.notifications valueForKey:@"method"], @[ @"notifications/initialized" ]);
  }
}

- (void)testListDocumentsMergesEveryAppNewestVersionFirst
{
  _provider.instances = @[
    [DEMCPBridgeFakeInstance instanceNamed:@"Release" version:@"231.0" documents:@[ @"aaaaa" ]],
    [DEMCPBridgeFakeInstance instanceNamed:@"Dev" version:@"233.0" documents:@[ @"bbbbb", @"ccccc" ]],
  ];
  [self _initialize];

  NSDictionary *const response = [self _callTool:@"list_documents" arguments:@{}];
  XCTAssertEqualObjects(response[@"id"], @7);
  NSData *const text = [[self _textOfToolResponse:response] dataUsingEncoding:NSUTF8StringEncoding];
  NSArray *const documents = [NSJSONSerialization JSONObjectWithData:text options:0 error:nil][@"documents"];
  XCTAssertEqualObjects([documents valueForKey:@"document"], (@[ @"bbbbb", @"ccccc", @"aaaaa" ]));
  XCTAssertEqualObjects([documents valueForKeyPath:@"app.name"], (@[ @"Dev", @"Dev", @"Release" ]));
}

- (void)testToolCallsGoToTheAppThatHasTheDocument
{
  _provider.instances = @[
    [DEMCPBridgeFakeInstance instanceNamed:@"Release" version:@"231.0" documents:@[ @"aaaaa" ]],
    [DEMCPBridgeFakeInstance instanceNamed:@"Dev" version:@"233.0" documents:@[ @"bbbbb" ]],
  ];
  [self _initialize];

  // Without a list_documents call first, the router finds the owner itself.
  NSDictionary *const read = [self _callTool:@"read" arguments:@{@"document" : @"aaaaa"}];
  XCTAssertEqualObjects(read[@"id"], @7);
  XCTAssertEqualObjects([self _textOfToolResponse:read], @"Release handled tools/call");

  NSDictionary *const unknown = [self _callTool:@"read" arguments:@{@"document" : @"zzzzz"}];
  XCTAssertEqualObjects(unknown[@"result"][@"isError"], @YES);
  XCTAssertTrue([[self _textOfToolResponse:unknown] containsString:@"Unknown document: zzzzz"]);
}

- (void)testAnAppThatQuitIsForgotten
{
  auto *const release = [DEMCPBridgeFakeInstance instanceNamed:@"Release" version:@"231.0" documents:@[ @"aaaaa" ]];
  _provider.instances = @[ release ];
  [self _initialize];
  [self _callTool:@"list_documents" arguments:@{}];

  release.running = NO;
  NSDictionary *const read = [self _callTool:@"read" arguments:@{@"document" : @"aaaaa"}];
  XCTAssertEqualObjects(read[@"result"][@"isError"], @YES);
  XCTAssertTrue([[self _textOfToolResponse:read] containsString:@"quit"]);
  XCTAssertEqual(_provider.instances.count, 0u);
}

@end

NS_ASSUME_NONNULL_END
