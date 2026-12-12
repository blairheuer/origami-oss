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

#import <MCPServer/DEMCPRequestHandler.h>
#import <MCPServer/DEMCPToolResult.h>

NS_ASSUME_NONNULL_BEGIN

@interface DEMCPRequestHandlerTestTool : NSObject <DEMCPTool>
@property (nullable, nonatomic, copy) NSDictionary<NSString *, id> *lastArguments;
@property (nonatomic, strong) DEMCPToolResult *result;
/// Answers on a later main queue turn instead of right away, like a tool waiting on the engine.
@property (nonatomic, assign) BOOL answersLater;
@end

@implementation DEMCPRequestHandlerTestTool

- (NSString *)name
{
  return @"echo";
}

- (NSString *)toolDescription
{
  return @"Echoes";
}

- (NSDictionary<NSString *, id> *)inputSchema
{
  return @{@"type" : @"object", @"properties" : @ {}};
}

- (void)resultForArguments:(NSDictionary<NSString *, id> *)arguments completion:(DEMCPToolCompletion)completion
{
  self.lastArguments = arguments;
  DEMCPToolResult *const result = self.result;
  if (!self.answersLater) {
    completion(result);
    return;
  }
  dispatch_async(dispatch_get_main_queue(), ^{
    completion(result);
  });
}

@end

@interface DEMCPRequestHandlerTests : XCTestCase
@end

@implementation DEMCPRequestHandlerTests {
  DEMCPRequestHandlerTestTool *_tool;
  DEMCPRequestHandler *_handler;
}

- (void)setUp
{
  [super setUp];
  _tool = [DEMCPRequestHandlerTestTool new];
  _tool.result = [DEMCPToolResult successWithJSONObject:@{@"documents" : @[]}];
  _handler = [[DEMCPRequestHandler alloc] initWithServerName:@"Origami Studio"
                                               serverVersion:@"231.0"
                                                instructions:@"Instructions"
                                                       tools:@[ _tool ]];
}

- (nullable NSDictionary<NSString *, id> *)_responseForRequest:(NSDictionary<NSString *, id> *)request
{
  NSData *const message = [NSJSONSerialization dataWithJSONObject:request options:0 error:nil];
  return [self _responseForMessage:message];
}

/// Waits for the handler's answer, which comes right away or, for a tool that answers later, on a later main queue turn.
- (nullable NSDictionary<NSString *, id> *)_responseForMessage:(NSData *)message
{
  NSMutableArray<NSData *> *const responses = [NSMutableArray array];
  XCTestExpectation *const answered = [self expectationWithDescription:@"answered"];
  [_handler handleMessage:message
               completion:^(NSData *_Nullable response) {
                 if (NSData *const answer = response) {
                   [responses addObject:answer];
                 }
                 [answered fulfill];
               }];
  [self waitForExpectations:@[ answered ] timeout:5];
  NSData *const response = responses.firstObject;
  return response ? [NSJSONSerialization JSONObjectWithData:response options:0 error:nil] : nil;
}

- (void)testAToolThatAnswersLater_isAnsweredWhenItDoes
{
  _tool.answersLater = YES;
  NSDictionary *const response = [self _responseForRequest:@{
    @"jsonrpc" : @"2.0",
    @"id" : @7,
    @"method" : @"tools/call",
    @"params" : @ {@"name" : @"echo", @"arguments" : @ {}},
  }];
  XCTAssertEqualObjects(response[@"id"], @7);
  XCTAssertEqualObjects(response[@"result"][@"isError"], @NO);
}

- (void)testInitializeAcceptsASupportedVersionAndFallsBackToTheNewestOtherwise
{
  NSDictionary *const supported = [self _responseForRequest:@{
    @"jsonrpc" : @"2.0",
    @"id" : @1,
    @"method" : @"initialize",
    @"params" : @ {@"protocolVersion" : @"2025-03-26"},
  }];
  XCTAssertEqualObjects(supported[@"id"], @1);
  XCTAssertEqualObjects(supported[@"result"][@"protocolVersion"], @"2025-03-26");
  XCTAssertEqualObjects(supported[@"result"][@"serverInfo"], (@{@"name" : @"Origami Studio", @"version" : @"231.0"}));
  XCTAssertEqualObjects(supported[@"result"][@"capabilities"], (@{@"tools" : @ {@"listChanged" : @NO}}));
  XCTAssertEqualObjects(supported[@"result"][@"instructions"], @"Instructions");

  NSDictionary *const unsupported = [self _responseForRequest:@{
    @"jsonrpc" : @"2.0",
    @"id" : @"a",
    @"method" : @"initialize",
    @"params" : @ {@"protocolVersion" : @"1999-01-01"},
  }];
  XCTAssertEqualObjects(unsupported[@"id"], @"a");
  XCTAssertEqualObjects(unsupported[@"result"][@"protocolVersion"],
                        [DEMCPRequestHandler supportedProtocolVersions].firstObject);
}

- (void)testToolsListDescribesEachTool
{
  NSDictionary *const response =
    [self _responseForRequest:@{@"jsonrpc" : @"2.0", @"id" : @2, @"method" : @"tools/list"}];
  XCTAssertEqualObjects(response[@"result"][@"tools"], (@[ @{
                          @"name" : @"echo",
                          @"description" : @"Echoes",
                          @"inputSchema" : @ {@"type" : @"object", @"properties" : @ {}},
                        } ]));
}

- (void)testToolsCallReturnsTheResultAsJSONText
{
  NSDictionary *const response = [self _responseForRequest:@{
    @"jsonrpc" : @"2.0",
    @"id" : @3,
    @"method" : @"tools/call",
    @"params" : @ {@"name" : @"echo", @"arguments" : @ {@"document" : @"k7q2m"}},
  }];
  XCTAssertEqualObjects(_tool.lastArguments, @{@"document" : @"k7q2m"});
  XCTAssertEqualObjects(response[@"result"], (@{
                          @"content" : @[ @{@"type" : @"text", @"text" : @"{\"documents\":[]}"} ],
                          @"isError" : @NO,
                        }));
}

- (void)testToolsCallReportsAToolErrorAsAnErrorResult
{
  _tool.result = [DEMCPToolResult errorWithMessage:@"Unknown document: zzzzz"];
  NSDictionary *const response = [self _responseForRequest:@{
    @"jsonrpc" : @"2.0",
    @"id" : @4,
    @"method" : @"tools/call",
    @"params" : @ {@"name" : @"echo"},
  }];
  XCTAssertEqualObjects(_tool.lastArguments, @{});
  XCTAssertEqualObjects(response[@"result"], (@{
                          @"content" : @[ @{@"type" : @"text", @"text" : @"Unknown document: zzzzz"} ],
                          @"isError" : @YES,
                        }));
}

- (void)testProtocolErrors
{
  NSDictionary *const unknownTool = [self _responseForRequest:@{
    @"jsonrpc" : @"2.0",
    @"id" : @5,
    @"method" : @"tools/call",
    @"params" : @ {@"name" : @"nope"},
  }];
  XCTAssertEqualObjects(unknownTool[@"error"][@"code"], @(-32602));

  NSDictionary *const unknownMethod =
    [self _responseForRequest:@{@"jsonrpc" : @"2.0", @"id" : @6, @"method" : @"resources/list"}];
  XCTAssertEqualObjects(unknownMethod[@"error"][@"code"], @(-32601));

  NSDictionary *const parseError = [self _responseForMessage:[@"{not json" dataUsingEncoding:NSUTF8StringEncoding]];
  XCTAssertEqualObjects(parseError[@"error"][@"code"], @(-32700));
  XCTAssertEqualObjects(parseError[@"id"], [NSNull null]);

  NSDictionary *const invalidRequest =
    [self _responseForRequest:@{@"jsonrpc" : @"1.0", @"id" : @7, @"method" : @"ping"}];
  XCTAssertEqualObjects(invalidRequest[@"error"][@"code"], @(-32600));
  XCTAssertEqualObjects(invalidRequest[@"id"], @7);
}

- (void)testPingAnswersAndNotificationsDoNot
{
  NSDictionary *const ping = [self _responseForRequest:@{@"jsonrpc" : @"2.0", @"id" : @8, @"method" : @"ping"}];
  XCTAssertEqualObjects(ping[@"result"], @{});

  NSDictionary *const notificationResponse =
    [self _responseForRequest:@{@"jsonrpc" : @"2.0", @"method" : @"notifications/initialized"}];
  XCTAssertNil(notificationResponse);
}

@end

NS_ASSUME_NONNULL_END
