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

#import <Common/DDocument.h>
#import <EditorLib/DEDocument.h>
#import <EditorLib/DEDocumentController.h>
#import <EditorLib/DEDocumentRegistry.h>
#import <EditorLib/DEModelController.h>
#import <EditorMCP/DEMCPListComponentsTool.h>
#import <EditorMCP/DEMCPOrigamiFile.h>
#import <EditorMCP/DEMCPReadTool.h>
#import <EditorTestInfra/DETestEditor.h>
#import <EditorTestInfra/DTComposition.h>
#import <MCPServer/DEMCPTool.h>
#import <MCPServer/DEMCPToolResult.h>
#import <Utils/DESafeAccess.h>

using namespace diamond::engine;

NS_ASSUME_NONNULL_BEGIN

@interface DEMCPReadPathTests : XCTestCase
@end

@implementation DEMCPReadPathTests {
  DETestEditor *_testEditor;
  DEDocument *_document;
  DEDocumentController *_documentController;
  NSString *_session;
  NSURL *_directory;
}

- (void)setUp
{
  [super setUp];
  _directory = [NSURL fileURLWithPath:[NSTemporaryDirectory() stringByAppendingPathComponent:NSUUID.UUID.UUIDString]
                          isDirectory:YES];
  XCTAssertTrue([NSFileManager.defaultManager createDirectoryAtURL:_directory
                                       withIntermediateDirectories:YES
                                                        attributes:nil
                                                             error:nil]);
  DTComposition composition =
    DTComposition(1000)
      .mainComponent(DTMainComponent("Card", 5000).child(DTSplitter(Type::FLOAT, "Inner", 5100)))
      .child(DTPatchComponentInstance("Card", 6000))
      .child(DTSplitter(Type::FLOAT, "Speed", 2000))
      .child(DTScreen(4000).child(DTRectangle(4100)));
  NSError *error = nil;
  _testEditor = [DETestEditor editorFromTestComposition:composition test:self error:&error];
  XCTAssertNil(error);
  _documentController = DEDocumentController.sharedDocumentController;
  _document = [[DEDocument alloc] init];
  _document.fileType = DOrigamiDocumentType;
  [_document.modelController loadFromComposition:_testEditor.editor.modelController.composition
                                       andValues:_testEditor.editor.modelController.portValues];
  _session = [_documentController.documentRegistry registerDocument:_document];
}

- (void)tearDown
{
  [_documentController.documentRegistry unregisterDocument:_document];
  [_document close];
  [NSFileManager.defaultManager removeItemAtURL:_directory error:nil];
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

- (NSDictionary<NSString *, id> *)_read:(NSDictionary<NSString *, id> *)arguments
{
  return [self _call:[[DEMCPReadTool alloc] initWithDocumentController:_documentController] arguments:arguments];
}

- (NSString *)_savedPath
{
  NSURL *const url = [_directory URLByAppendingPathComponent:@"saved.origami" isDirectory:NO];
  XCTestExpectation *const saved = [self expectationWithDescription:@"save"];
  [_document saveToURL:url
                ofType:DOrigamiDocumentType
      forSaveOperation:NSSaveAsOperation
     completionHandler:^(NSError *error) {
       XCTAssertNil(error);
       [saved fulfill];
     }];
  [self waitForExpectations:@[ saved ] timeout:30];
  return url.path ?: @"";
}

- (void)_assertGraph:(NSDictionary<NSString *, id> *)read equals:(NSDictionary<NSString *, id> *)reference
{
  XCTAssertNil(read[@"error"], @"%@", read);
  XCTAssertEqualObjects(read[@"patches"], reference[@"patches"]);
  XCTAssertEqualObjects(read[@"layers"], reference[@"layers"]);
  XCTAssertEqualObjects(read[@"comments"], reference[@"comments"]);
}

- (void)test_closedFile_readsLikeTheOpenDocument
{
  NSString *const path = [self _savedPath];
  NSDictionary *const read = [self _read:@{@"path" : path}];
  [self _assertGraph:read equals:[self _read:@{@"document" : _session}]];
  XCTAssertEqualObjects(read[@"editable"], @NO);

  id<DEMCPTool> const list = [[DEMCPListComponentsTool alloc] initWithDocumentController:_documentController];
  NSDictionary *const components = [self _call:list arguments:@{@"path" : path}];
  XCTAssertEqualObjects(components[@"components"],
                        [self _call:list arguments:@{@"document" : _session}][@"components"]);
  NSString *const prototype =
    DESafeString(DESafeDictionary(DESafeArray(components[@"components"]).firstObject)[@"component"]);
  XCTAssertNotNil(prototype);
  [self _assertGraph:[self _read:@{@"path" : path, @"component" : prototype ?: @""}]
              equals:[self _read:@{@"document" : _session, @"component" : prototype ?: @""}]];
}

- (void)test_onlyAbsolutePathsToReadableOrigamiFiles_areAccepted
{
  NSString *const path = [self _savedPath];
  XCTAssertNotNil(DEMCPOrigamiFileURL(path));
  XCTAssertNil(DEMCPOrigamiFileURL(nil));
  XCTAssertNil(DEMCPOrigamiFileURL(path.lastPathComponent));
  XCTAssertNil(DEMCPOrigamiFileURL([path.stringByDeletingPathExtension stringByAppendingPathExtension:@"diamond"]));
  XCTAssertNil(DEMCPOrigamiFileURL(_directory.path));
  XCTAssertNil(DEMCPOrigamiFileURL([_directory.path stringByAppendingPathComponent:@"missing.origami"]));
  NSDictionary *const both = [self _read:@{@"document" : _session, @"path" : path}];
  XCTAssertEqualObjects(both[@"error"], @"Pass document or path, not both.");
  NSDictionary *const neither = [self _read:@{}];
  XCTAssertEqualObjects(
    neither[@"error"],
    @"Missing `document` or `path`. Call list_documents for the open documents, or pass a .origami file.");
  NSDictionary *const nullDocument = [self _read:@{@"document" : NSNull.null, @"path" : path}];
  XCTAssertNil(nullDocument[@"error"]);
}

@end

NS_ASSUME_NONNULL_END
