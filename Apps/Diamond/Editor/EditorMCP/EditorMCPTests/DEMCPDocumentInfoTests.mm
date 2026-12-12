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

#import <Common/DDocumentInfoModel.h>
#import <EditorLib/DEDocument.h>
#import <EditorLib/DEDocumentController.h>
#import <EditorLib/DEDocumentRegistry.h>
#import <EditorMCP/DEMCPDocumentInfoTool.h>
#import <EditorMCP/DEMCPSetDocumentInfoTool.h>
#import <MCPServer/DEMCPTool.h>
#import <MCPServer/DEMCPToolResult.h>
#import <Utils/DESafeAccess.h>

NS_ASSUME_NONNULL_BEGIN

@interface DEMCPDocumentInfoTests : XCTestCase
@end

@implementation DEMCPDocumentInfoTests {
  DEDocumentController *_documentController;
  DEDocument *_document;
  NSString *_session;
}

- (void)setUp
{
  [super setUp];
  _documentController = DEDocumentController.sharedDocumentController;
  _document = [[DEDocument alloc] init];
  _session = [_documentController.documentRegistry registerDocument:_document];
}

- (void)tearDown
{
  [_documentController.documentRegistry unregisterDocument:_document];
  [_document close];
  [super tearDown];
}

- (NSDictionary<NSString *, id> *)_call:(id<DEMCPTool>)tool arguments:(NSDictionary<NSString *, id> *)arguments
{
  NSMutableDictionary<NSString *, id> *const answer = [NSMutableDictionary dictionary];
  XCTestExpectation *const answered = [self expectationWithDescription:tool.name];
  [tool resultForArguments:arguments
                completion:^(DEMCPToolResult *result) {
                  [result
                    mapSuccess:^id(id object) {
                      [answer addEntriesFromDictionary:DESafeDictionary(object) ?: @ {}];
                      return @YES;
                    }
                    error:^id(NSString *message) {
                      answer[@"error"] = message;
                      return @NO;
                    }];
                  [answered fulfill];
                }];
  [self waitForExpectations:@[ answered ] timeout:30];
  return answer;
}

- (void)test_setDocumentInfo_keepsFieldsNotPassed
{
  _document.infoModel =
    [[[[DDocumentInfoModel defaultInfoModel] modelWithName:@"Drag"] modelWithAuthor:@"Ada"] modelWithVersion:@"2"];

  NSDictionary *const set =
    [self _call:[[DEMCPSetDocumentInfoTool alloc] initWithDocumentController:_documentController]
      arguments:@{@"document" : _session, @"description" : @"Drags a card", @"author" : @""}];
  NSDictionary *const expected = @{@"name" : @"Drag", @"description" : @"Drags a card", @"version" : @"2"};
  XCTAssertEqualObjects(set, expected);
  XCTAssertEqualObjects([self _call:[[DEMCPDocumentInfoTool alloc] initWithDocumentController:_documentController]
                          arguments:@{@"document" : _session}],
                        expected);
}

- (void)test_setDocumentInfo_copiesAndClearsThePreviewVideo
{
  NSString *const clip = [NSTemporaryDirectory() stringByAppendingPathComponent:@"DEMCPDocumentInfoTests.mov"];
  XCTAssertTrue([[@"not a real movie" dataUsingEncoding:NSUTF8StringEncoding] writeToFile:clip atomically:YES]);
  DEMCPSetDocumentInfoTool *const set =
    [[DEMCPSetDocumentInfoTool alloc] initWithDocumentController:_documentController];

  NSDictionary *const attached = [self _call:set arguments:@{@"document" : _session, @"previewVideo" : clip}];
  NSString *const stored = DESafeString(attached[@"previewVideo"]);
  XCTAssertTrue([stored hasPrefix:@"preview-video"], @"%@", attached);
  NSDictionary *const notAVideo = [self _call:set
                                    arguments:@{@"document" : _session, @"previewVideo" : @"/tmp/clip.txt"}];
  XCTAssertNotNil(notAVideo[@"error"]);
  NSDictionary *const cleared = [self _call:set arguments:@{@"document" : _session, @"previewVideo" : @""}];
  XCTAssertNil(cleared[@"previewVideo"], @"%@", cleared);
  [NSFileManager.defaultManager removeItemAtPath:clip error:nil];
}

@end

NS_ASSUME_NONNULL_END
