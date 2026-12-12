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
#import "DEJOutlineViewController.h"

@interface DEJClipboardTests : XCTestCase
@end

@implementation DEJClipboardTests

#pragma mark - Pasteboard Serialization

- (void)testCopyNodeToPasteboard
{
  // Create a container node to copy (NSJSONSerialization requires top-level array/dict)
  DEJNode *node = [DEJNode nodeWithType:DEJNodeTypeObject];
  node.key = @"testKey";

  DEJNode *child = [DEJNode nodeWithType:DEJNodeTypeString];
  child.key = @"value";
  child.value = @"testValue";
  [node addChild:child];

  // Copy to pasteboard
  NSPasteboard *pasteboard = [NSPasteboard generalPasteboard];
  [pasteboard clearContents];

  id jsonObject = [node jsonObject];
  NSData *jsonData = [NSJSONSerialization dataWithJSONObject:jsonObject options:0 error:nil];
  NSString *jsonString = [[NSString alloc] initWithData:jsonData encoding:NSUTF8StringEncoding];

  NSDictionary *pasteboardData = @{@"json" : jsonString, @"key" : node.key};
  NSData *customData = [NSJSONSerialization dataWithJSONObject:pasteboardData options:0 error:nil];

  [pasteboard declareTypes:@[ DEJNodePasteboardType, NSPasteboardTypeString ] owner:nil];
  [pasteboard setData:customData forType:DEJNodePasteboardType];
  [pasteboard setString:jsonString forType:NSPasteboardTypeString];

  // Verify pasteboard contains data
  XCTAssertNotNil([pasteboard dataForType:DEJNodePasteboardType]);
  XCTAssertNotNil([pasteboard stringForType:NSPasteboardTypeString]);
}

- (void)testPasteNodeFromCustomType
{
  // Set up pasteboard with custom type
  NSPasteboard *pasteboard = [NSPasteboard generalPasteboard];
  [pasteboard clearContents];

  NSDictionary *pasteboardData = @{@"json" : @"\"pastedValue\"", @"key" : @"pastedKey"};
  NSData *customData = [NSJSONSerialization dataWithJSONObject:pasteboardData options:0 error:nil];
  [pasteboard setData:customData forType:DEJNodePasteboardType];

  // Read from pasteboard
  NSData *readData = [pasteboard dataForType:DEJNodePasteboardType];
  XCTAssertNotNil(readData);

  NSDictionary *readPasteboardData = [NSJSONSerialization JSONObjectWithData:readData options:0 error:nil];
  NSString *jsonString = readPasteboardData[@"json"];
  NSString *key = readPasteboardData[@"key"];

  XCTAssertEqualObjects(jsonString, @"\"pastedValue\"");
  XCTAssertEqualObjects(key, @"pastedKey");
}

- (void)testPasteNodeFromJSONString
{
  // Set up pasteboard with plain JSON string (external paste)
  NSPasteboard *pasteboard = [NSPasteboard generalPasteboard];
  [pasteboard clearContents];

  NSString *jsonString = @"{\"name\": \"John\", \"age\": 30}";
  [pasteboard setString:jsonString forType:NSPasteboardTypeString];

  // Read and parse
  NSString *readString = [pasteboard stringForType:NSPasteboardTypeString];
  XCTAssertNotNil(readString);

  NSData *jsonData = [readString dataUsingEncoding:NSUTF8StringEncoding];
  id jsonObject = [NSJSONSerialization JSONObjectWithData:jsonData options:0 error:nil];

  XCTAssertTrue([jsonObject isKindOfClass:[NSDictionary class]]);
  XCTAssertEqualObjects(jsonObject[@"name"], @"John");
  XCTAssertEqualObjects(jsonObject[@"age"], @30);
}

#pragma mark - Deep Copy for Clipboard

- (void)testDeepCopyPreservesStructure
{
  // Create a complex node structure
  DEJNode *original = [DEJNode nodeWithType:DEJNodeTypeObject];
  original.key = @"root";

  DEJNode *child1 = [DEJNode nodeWithType:DEJNodeTypeArray];
  child1.key = @"items";
  [original addChild:child1];

  DEJNode *arrayItem1 = [DEJNode nodeWithType:DEJNodeTypeString];
  arrayItem1.value = @"item1";
  [child1 addChild:arrayItem1];

  DEJNode *arrayItem2 = [DEJNode nodeWithType:DEJNodeTypeString];
  arrayItem2.value = @"item2";
  [child1 addChild:arrayItem2];

  // Deep copy
  DEJNode *copy = [original deepCopy];

  // Verify structure is preserved
  XCTAssertNotEqual(copy, original);
  XCTAssertEqualObjects(copy.key, @"root");
  XCTAssertEqual(copy.type, DEJNodeTypeObject);
  XCTAssertEqual(copy.childCount, 1);

  DEJNode *copiedChild = copy.children[0];
  XCTAssertNotEqual(copiedChild, child1);
  XCTAssertEqualObjects(copiedChild.key, @"items");
  XCTAssertEqual(copiedChild.type, DEJNodeTypeArray);
  XCTAssertEqual(copiedChild.childCount, 2);

  XCTAssertEqualObjects(copiedChild.children[0].value, @"item1");
  XCTAssertEqualObjects(copiedChild.children[1].value, @"item2");
}

- (void)testDeepCopyClearsParent
{
  DEJNode *parent = [DEJNode nodeWithType:DEJNodeTypeObject];
  DEJNode *child = [DEJNode nodeWithType:DEJNodeTypeString];
  child.key = @"test";
  [parent addChild:child];

  DEJNode *copy = [child deepCopy];

  XCTAssertNil(copy.parent);
  XCTAssertEqual(child.parent, parent);
}

#pragma mark - JSON Round-trip for Clipboard

- (void)testClipboardRoundTripString
{
  // For primitives, we wrap in an array for JSON serialization
  // Test that we can round-trip a string value by wrapping/unwrapping
  DEJNode *original = [DEJNode nodeWithType:DEJNodeTypeString];
  original.key = @"message";
  original.value = @"Hello, World!";

  // Serialize (wrap primitive in array for NSJSONSerialization)
  id jsonObject = [original jsonObject];
  NSArray *wrappedObject = @[ jsonObject ];
  NSData *jsonData = [NSJSONSerialization dataWithJSONObject:wrappedObject options:0 error:nil];

  // Deserialize (unwrap from array)
  NSArray *parsedArray = [NSJSONSerialization JSONObjectWithData:jsonData options:0 error:nil];
  id parsedObject = parsedArray.firstObject;
  DEJNode *restored = [DEJNode nodeFromJSONObject:parsedObject key:original.key];

  XCTAssertEqual(restored.type, DEJNodeTypeString);
  XCTAssertEqualObjects(restored.key, @"message");
  XCTAssertEqualObjects(restored.value, @"Hello, World!");
}

- (void)testClipboardRoundTripObject
{
  DEJNode *original = [DEJNode nodeWithType:DEJNodeTypeObject];
  original.key = @"config";

  DEJNode *child1 = [DEJNode nodeWithType:DEJNodeTypeBoolean];
  child1.key = @"enabled";
  child1.value = @YES;
  [original addChild:child1];

  DEJNode *child2 = [DEJNode nodeWithType:DEJNodeTypeNumber];
  child2.key = @"count";
  child2.value = @42;
  [original addChild:child2];

  // Serialize
  id jsonObject = [original jsonObject];
  NSData *jsonData = [NSJSONSerialization dataWithJSONObject:jsonObject options:0 error:nil];

  // Deserialize
  id parsedObject = [NSJSONSerialization JSONObjectWithData:jsonData options:0 error:nil];
  DEJNode *restored = [DEJNode nodeFromJSONObject:parsedObject key:original.key];

  XCTAssertEqual(restored.type, DEJNodeTypeObject);
  XCTAssertEqualObjects(restored.key, @"config");
  XCTAssertEqual(restored.childCount, 2);
}

- (void)testClipboardRoundTripArray
{
  DEJNode *original = [DEJNode nodeWithType:DEJNodeTypeArray];
  original.key = @"items";

  for (int i = 0; i < 3; i++) {
    DEJNode *item = [DEJNode nodeWithType:DEJNodeTypeNumber];
    item.value = @(i + 1);
    [original addChild:item];
  }

  // Serialize
  id jsonObject = [original jsonObject];
  NSData *jsonData = [NSJSONSerialization dataWithJSONObject:jsonObject options:0 error:nil];

  // Deserialize
  id parsedObject = [NSJSONSerialization JSONObjectWithData:jsonData options:0 error:nil];
  DEJNode *restored = [DEJNode nodeFromJSONObject:parsedObject key:original.key];

  XCTAssertEqual(restored.type, DEJNodeTypeArray);
  XCTAssertEqualObjects(restored.key, @"items");
  XCTAssertEqual(restored.childCount, 3);
  XCTAssertEqualObjects(restored.children[0].value, @1);
  XCTAssertEqualObjects(restored.children[1].value, @2);
  XCTAssertEqualObjects(restored.children[2].value, @3);
}

#pragma mark - External JSON Paste

- (void)testPasteExternalJSONObject
{
  NSString *externalJSON = @"{\"name\": \"External\", \"value\": 123}";
  NSData *jsonData = [externalJSON dataUsingEncoding:NSUTF8StringEncoding];
  id jsonObject = [NSJSONSerialization JSONObjectWithData:jsonData options:0 error:nil];

  DEJNode *node = [DEJNode nodeFromJSONObject:jsonObject key:nil];

  XCTAssertEqual(node.type, DEJNodeTypeObject);
  XCTAssertNil(node.key);
  XCTAssertEqual(node.childCount, 2);
}

- (void)testPasteExternalJSONArray
{
  NSString *externalJSON = @"[1, 2, 3, \"four\", true]";
  NSData *jsonData = [externalJSON dataUsingEncoding:NSUTF8StringEncoding];
  id jsonObject = [NSJSONSerialization JSONObjectWithData:jsonData options:0 error:nil];

  DEJNode *node = [DEJNode nodeFromJSONObject:jsonObject key:nil];

  XCTAssertEqual(node.type, DEJNodeTypeArray);
  XCTAssertNil(node.key);
  XCTAssertEqual(node.childCount, 5);
  XCTAssertEqual(node.children[0].type, DEJNodeTypeNumber);
  XCTAssertEqual(node.children[3].type, DEJNodeTypeString);
  XCTAssertEqual(node.children[4].type, DEJNodeTypeBoolean);
}

- (void)testPasteExternalJSONScalar
{
  // Note: NSJSONSerialization requires NSJSONReadingFragmentsAllowed to parse bare scalars
  NSString *externalJSON = @"\"just a string\"";
  NSData *jsonData = [externalJSON dataUsingEncoding:NSUTF8StringEncoding];
  id jsonObject = [NSJSONSerialization JSONObjectWithData:jsonData options:NSJSONReadingFragmentsAllowed error:nil];

  DEJNode *node = [DEJNode nodeFromJSONObject:jsonObject key:nil];

  XCTAssertEqual(node.type, DEJNodeTypeString);
  XCTAssertEqualObjects(node.value, @"just a string");
}

- (void)testPasteInvalidJSONReturnsNil
{
  NSString *invalidJSON = @"not valid json {";
  NSData *jsonData = [invalidJSON dataUsingEncoding:NSUTF8StringEncoding];
  NSError *error = nil;
  id jsonObject = [NSJSONSerialization JSONObjectWithData:jsonData options:0 error:&error];

  XCTAssertNil(jsonObject);
  XCTAssertNotNil(error);
}

@end
