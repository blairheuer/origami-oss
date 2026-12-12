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

#import "DEJDocument.h"
#import "DEJNode.h"

@interface DEJDocumentTests : XCTestCase
@end

@implementation DEJDocumentTests

#pragma mark - Factory Methods

- (void)testEmptyDocument
{
  DEJDocument *doc = [DEJDocument emptyDocument];

  XCTAssertNotNil(doc);
  XCTAssertNotNil(doc.rootNode);
  XCTAssertEqual(doc.rootNode.type, DEJNodeTypeObject);
  XCTAssertEqual(doc.rootNode.childCount, 0);
  XCTAssertNil(doc.fileURL);
  XCTAssertFalse(doc.isModified);
}

- (void)testDocumentWithValidData
{
  NSString *jsonString = @"{\"name\": \"test\", \"count\": 42}";
  NSData *data = [jsonString dataUsingEncoding:NSUTF8StringEncoding];

  NSError *error = nil;
  DEJDocument *doc = [DEJDocument documentWithData:data error:&error];

  XCTAssertNotNil(doc);
  XCTAssertNil(error);
  XCTAssertEqual(doc.rootNode.type, DEJNodeTypeObject);
  XCTAssertEqual(doc.rootNode.childCount, 2);
}

- (void)testDocumentWithEmptyData
{
  NSData *data = [NSData data];

  NSError *error = nil;
  DEJDocument *doc = [DEJDocument documentWithData:data error:&error];

  XCTAssertNil(doc);
  XCTAssertNotNil(error);
  XCTAssertEqualObjects(error.domain, @"DEJDocumentErrorDomain");
}

- (void)testDocumentWithInvalidJSON
{
  NSString *invalidJSON = @"{ invalid json }";
  NSData *data = [invalidJSON dataUsingEncoding:NSUTF8StringEncoding];

  NSError *error = nil;
  DEJDocument *doc = [DEJDocument documentWithData:data error:&error];

  XCTAssertNil(doc);
  XCTAssertNotNil(error);
}

- (void)testDocumentWithArray
{
  NSString *jsonString = @"[1, 2, 3]";
  NSData *data = [jsonString dataUsingEncoding:NSUTF8StringEncoding];

  NSError *error = nil;
  DEJDocument *doc = [DEJDocument documentWithData:data error:&error];

  XCTAssertNotNil(doc);
  XCTAssertNil(error);
  XCTAssertEqual(doc.rootNode.type, DEJNodeTypeArray);
  XCTAssertEqual(doc.rootNode.childCount, 3);
}

#pragma mark - Serialization

- (void)testJsonDataRoundTrip
{
  NSDictionary *original =
    @{@"string" : @"hello", @"number" : @42, @"boolean" : @YES, @"null" : [NSNull null], @"array" : @[ @1, @2, @3 ]};

  NSData *originalData = [NSJSONSerialization dataWithJSONObject:original options:0 error:nil];
  DEJDocument *doc = [DEJDocument documentWithData:originalData error:nil];

  NSError *error = nil;
  NSData *outputData = [doc jsonDataWithError:&error];

  XCTAssertNotNil(outputData);
  XCTAssertNil(error);

  id outputObject = [NSJSONSerialization JSONObjectWithData:outputData options:0 error:nil];
  XCTAssertEqualObjects(outputObject, original);
}

- (void)testJsonString
{
  DEJDocument *doc = [DEJDocument emptyDocument];
  DEJNode *child = [DEJNode nodeWithType:DEJNodeTypeString];
  child.key = @"message";
  child.value = @"hello";
  [doc.rootNode addChild:child];

  NSString *jsonString = [doc jsonString];

  XCTAssertNotNil(jsonString);
  XCTAssertTrue([jsonString containsString:@"message"]);
  XCTAssertTrue([jsonString containsString:@"hello"]);
}

- (void)testJsonStringPrettyPrinted
{
  DEJDocument *doc = [DEJDocument emptyDocument];
  DEJNode *child = [DEJNode nodeWithType:DEJNodeTypeNumber];
  child.key = @"value";
  child.value = @123;
  [doc.rootNode addChild:child];

  NSString *jsonString = [doc jsonString];

  // Pretty printed JSON should have newlines
  XCTAssertTrue([jsonString containsString:@"\n"]);
}

#pragma mark - Modification Tracking

- (void)testMarkModified
{
  DEJDocument *doc = [DEJDocument emptyDocument];

  XCTAssertFalse(doc.isModified);

  [doc markModified];

  XCTAssertTrue(doc.isModified);
}

- (void)testClearModified
{
  DEJDocument *doc = [DEJDocument emptyDocument];
  [doc markModified];

  XCTAssertTrue(doc.isModified);

  [doc clearModified];

  XCTAssertFalse(doc.isModified);
}

#pragma mark - Complex Documents

- (void)testNestedDocumentRoundTrip
{
  NSString *complexJSON = @"{"
                          @"  \"users\": ["
                          @"    {\"name\": \"Alice\", \"age\": 30, \"active\": true},"
                          @"    {\"name\": \"Bob\", \"age\": 25, \"active\": false}"
                          @"  ],"
                          @"  \"meta\": {"
                          @"    \"version\": 1,"
                          @"    \"tags\": [\"test\", \"sample\"]"
                          @"  }"
                          @"}";

  NSData *data = [complexJSON dataUsingEncoding:NSUTF8StringEncoding];
  id originalObject = [NSJSONSerialization JSONObjectWithData:data options:0 error:nil];

  DEJDocument *doc = [DEJDocument documentWithData:data error:nil];
  XCTAssertNotNil(doc);

  NSData *outputData = [doc jsonDataWithError:nil];
  id outputObject = [NSJSONSerialization JSONObjectWithData:outputData options:0 error:nil];

  XCTAssertEqualObjects(outputObject, originalObject);
}

- (void)testDeeplyNestedDocument
{
  // Create a deeply nested structure
  NSMutableDictionary *current = [NSMutableDictionary dictionary];
  NSDictionary *root = current;

  for (int i = 0; i < 10; i++) {
    NSMutableDictionary *next = [NSMutableDictionary dictionary];
    current[[NSString stringWithFormat:@"level%d", i]] = next;
    current = next;
  }
  current[@"value"] = @"deep";

  NSData *data = [NSJSONSerialization dataWithJSONObject:root options:0 error:nil];
  DEJDocument *doc = [DEJDocument documentWithData:data error:nil];

  XCTAssertNotNil(doc);

  NSData *outputData = [doc jsonDataWithError:nil];
  id outputObject = [NSJSONSerialization JSONObjectWithData:outputData options:0 error:nil];

  XCTAssertEqualObjects(outputObject, root);
}

#pragma mark - Edge Cases

- (void)testEmptyObject
{
  NSString *jsonString = @"{}";
  NSData *data = [jsonString dataUsingEncoding:NSUTF8StringEncoding];

  DEJDocument *doc = [DEJDocument documentWithData:data error:nil];

  XCTAssertNotNil(doc);
  XCTAssertEqual(doc.rootNode.type, DEJNodeTypeObject);
  XCTAssertEqual(doc.rootNode.childCount, 0);
}

- (void)testEmptyArray
{
  NSString *jsonString = @"[]";
  NSData *data = [jsonString dataUsingEncoding:NSUTF8StringEncoding];

  DEJDocument *doc = [DEJDocument documentWithData:data error:nil];

  XCTAssertNotNil(doc);
  XCTAssertEqual(doc.rootNode.type, DEJNodeTypeArray);
  XCTAssertEqual(doc.rootNode.childCount, 0);
}

- (void)testUnicodeContent
{
  NSString *jsonString = @"{\"emoji\": \"🎉\", \"chinese\": \"中文\", \"arabic\": \"عربي\"}";
  NSData *data = [jsonString dataUsingEncoding:NSUTF8StringEncoding];

  DEJDocument *doc = [DEJDocument documentWithData:data error:nil];
  XCTAssertNotNil(doc);

  NSData *outputData = [doc jsonDataWithError:nil];
  NSString *outputString = [[NSString alloc] initWithData:outputData encoding:NSUTF8StringEncoding];

  XCTAssertTrue([outputString containsString:@"🎉"]);
  XCTAssertTrue([outputString containsString:@"中文"]);
  XCTAssertTrue([outputString containsString:@"عربي"]);
}

- (void)testSpecialCharactersInStrings
{
  NSString *jsonString = @"{\"escaped\": \"line1\\nline2\\ttab\"}";
  NSData *data = [jsonString dataUsingEncoding:NSUTF8StringEncoding];

  DEJDocument *doc = [DEJDocument documentWithData:data error:nil];
  XCTAssertNotNil(doc);

  DEJNode *escapedNode = doc.rootNode.children[0];
  XCTAssertEqualObjects(escapedNode.value, @"line1\nline2\ttab");
}

- (void)testLargeNumbers
{
  NSString *jsonString = @"{\"big\": 9999999999999999, \"float\": 3.14159265358979}";
  NSData *data = [jsonString dataUsingEncoding:NSUTF8StringEncoding];

  DEJDocument *doc = [DEJDocument documentWithData:data error:nil];
  XCTAssertNotNil(doc);

  NSData *outputData = [doc jsonDataWithError:nil];
  id outputObject = [NSJSONSerialization JSONObjectWithData:outputData options:0 error:nil];

  XCTAssertNotNil(outputObject[@"big"]);
  XCTAssertNotNil(outputObject[@"float"]);
}

@end
