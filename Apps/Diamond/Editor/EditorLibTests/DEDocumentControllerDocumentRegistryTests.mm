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

#import <AppKit/AppKit.h>
#import <EditorLib/DEDocumentController.h>
#import <EditorLib/DEDocumentRegistry.h>

@interface DEDocumentControllerDocumentRegistryTests : XCTestCase
@end

@implementation DEDocumentControllerDocumentRegistryTests {
  DEDocumentController *_documentController;
}

- (void)setUp
{
  [super setUp];
  _documentController = DEDocumentController.sharedDocumentController;
  XCTAssertTrue([_documentController isKindOfClass:DEDocumentController.class],
                @"Shared document controller is %@",
                _documentController.class);
}

- (void)test_addingADocument_registersIt_untilItIsRemoved
{
  DEDocumentRegistry *const registry = _documentController.documentRegistry;
  NSDocument *const document = [NSDocument new];

  // 1. Add the document.
  [_documentController addDocument:document];

  // E1: It has a session identifier that resolves back to it.
  NSString *const firstIdentifier = [registry sessionIdentifierForDocument:document];
  XCTAssertNotNil(firstIdentifier);
  XCTAssertEqual([registry documentForSessionIdentifier:firstIdentifier], document);

  // 2. Remove the document.
  [_documentController removeDocument:document];

  // E2: It is no longer registered.
  XCTAssertNil([registry sessionIdentifierForDocument:document]);
  XCTAssertNil([registry documentForSessionIdentifier:firstIdentifier]);

  // 3. Add it again.
  [_documentController addDocument:document];

  // E3: It gets a new session identifier.
  NSString *const secondIdentifier = [registry sessionIdentifierForDocument:document];
  XCTAssertNotNil(secondIdentifier);
  XCTAssertNotEqualObjects(secondIdentifier, firstIdentifier);

  [_documentController removeDocument:document];
}

@end
