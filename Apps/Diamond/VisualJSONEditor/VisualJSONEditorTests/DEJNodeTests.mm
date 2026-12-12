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

#import "DEJNode.h"
#import "DEJNodeType.h"

@interface DEJNodeTests : XCTestCase
@end

@implementation DEJNodeTests

#pragma mark - Factory Methods

- (void)testNodeWithTypeString
{
  DEJNode *node = [DEJNode nodeWithType:DEJNodeTypeString];

  XCTAssertEqual(node.type, DEJNodeTypeString);
  XCTAssertEqualObjects(node.value, @"");
  XCTAssertEqual(node.childCount, 0);
}

- (void)testNodeWithTypeNumber
{
  DEJNode *node = [DEJNode nodeWithType:DEJNodeTypeNumber];

  XCTAssertEqual(node.type, DEJNodeTypeNumber);
  XCTAssertEqualObjects(node.value, @0);
  XCTAssertEqual(node.childCount, 0);
}

- (void)testNodeWithTypeBoolean
{
  DEJNode *node = [DEJNode nodeWithType:DEJNodeTypeBoolean];

  XCTAssertEqual(node.type, DEJNodeTypeBoolean);
  XCTAssertEqualObjects(node.value, @NO);
  XCTAssertEqual(node.childCount, 0);
}

- (void)testNodeWithTypeNull
{
  DEJNode *node = [DEJNode nodeWithType:DEJNodeTypeNull];

  XCTAssertEqual(node.type, DEJNodeTypeNull);
  XCTAssertNil(node.value);
  XCTAssertEqual(node.childCount, 0);
}

- (void)testNodeWithTypeObject
{
  DEJNode *node = [DEJNode nodeWithType:DEJNodeTypeObject];

  XCTAssertEqual(node.type, DEJNodeTypeObject);
  XCTAssertNil(node.value);
  XCTAssertEqual(node.childCount, 0);
}

- (void)testNodeWithTypeArray
{
  DEJNode *node = [DEJNode nodeWithType:DEJNodeTypeArray];

  XCTAssertEqual(node.type, DEJNodeTypeArray);
  XCTAssertNil(node.value);
  XCTAssertEqual(node.childCount, 0);
}

#pragma mark - Parsing from JSON

- (void)testNodeFromJSONString
{
  DEJNode *node = [DEJNode nodeFromJSONObject:@"hello" key:@"message"];

  XCTAssertEqual(node.type, DEJNodeTypeString);
  XCTAssertEqualObjects(node.key, @"message");
  XCTAssertEqualObjects(node.value, @"hello");
}

- (void)testNodeFromJSONNumber
{
  DEJNode *node = [DEJNode nodeFromJSONObject:@42 key:@"count"];

  XCTAssertEqual(node.type, DEJNodeTypeNumber);
  XCTAssertEqualObjects(node.key, @"count");
  XCTAssertEqualObjects(node.value, @42);
}

- (void)testNodeFromJSONBooleanTrue
{
  DEJNode *node = [DEJNode nodeFromJSONObject:@YES key:@"enabled"];

  XCTAssertEqual(node.type, DEJNodeTypeBoolean);
  XCTAssertEqualObjects(node.key, @"enabled");
  XCTAssertEqualObjects(node.value, @YES);
}

- (void)testNodeFromJSONBooleanFalse
{
  DEJNode *node = [DEJNode nodeFromJSONObject:@NO key:@"disabled"];

  XCTAssertEqual(node.type, DEJNodeTypeBoolean);
  XCTAssertEqualObjects(node.key, @"disabled");
  XCTAssertEqualObjects(node.value, @NO);
}

- (void)testNodeFromJSONNull
{
  DEJNode *node = [DEJNode nodeFromJSONObject:[NSNull null] key:@"nothing"];

  XCTAssertEqual(node.type, DEJNodeTypeNull);
  XCTAssertEqualObjects(node.key, @"nothing");
}

- (void)testNodeFromJSONNil
{
  DEJNode *node = [DEJNode nodeFromJSONObject:nil key:@"nothing"];

  XCTAssertEqual(node.type, DEJNodeTypeNull);
  XCTAssertEqualObjects(node.key, @"nothing");
}

- (void)testNodeFromJSONObject
{
  NSDictionary *dict = @{@"name" : @"John", @"age" : @30};
  DEJNode *node = [DEJNode nodeFromJSONObject:dict key:nil];

  XCTAssertEqual(node.type, DEJNodeTypeObject);
  XCTAssertNil(node.key);
  XCTAssertEqual(node.childCount, 2);

  // Children should be sorted by key
  DEJNode *ageChild = node.children[0];
  XCTAssertEqualObjects(ageChild.key, @"age");
  XCTAssertEqual(ageChild.type, DEJNodeTypeNumber);
  XCTAssertEqualObjects(ageChild.value, @30);

  DEJNode *nameChild = node.children[1];
  XCTAssertEqualObjects(nameChild.key, @"name");
  XCTAssertEqual(nameChild.type, DEJNodeTypeString);
  XCTAssertEqualObjects(nameChild.value, @"John");
}

- (void)testNodeFromJSONArray
{
  NSArray *array = @[ @"one", @"two", @"three" ];
  DEJNode *node = [DEJNode nodeFromJSONObject:array key:@"items"];

  XCTAssertEqual(node.type, DEJNodeTypeArray);
  XCTAssertEqualObjects(node.key, @"items");
  XCTAssertEqual(node.childCount, 3);

  for (NSUInteger i = 0; i < node.childCount; i++) {
    DEJNode *child = node.children[i];
    XCTAssertNil(child.key);
    XCTAssertEqual(child.type, DEJNodeTypeString);
  }
}

- (void)testNodeFromNestedJSON
{
  NSDictionary *nested = @{@"person" : @ {@"name" : @"Alice", @"hobbies" : @[ @"reading", @"coding" ]}};
  DEJNode *node = [DEJNode nodeFromJSONObject:nested key:nil];

  XCTAssertEqual(node.type, DEJNodeTypeObject);
  XCTAssertEqual(node.childCount, 1);

  DEJNode *personNode = node.children[0];
  XCTAssertEqualObjects(personNode.key, @"person");
  XCTAssertEqual(personNode.type, DEJNodeTypeObject);
  XCTAssertEqual(personNode.childCount, 2);

  // hobbies (comes before name alphabetically)
  DEJNode *hobbiesNode = personNode.children[0];
  XCTAssertEqualObjects(hobbiesNode.key, @"hobbies");
  XCTAssertEqual(hobbiesNode.type, DEJNodeTypeArray);
  XCTAssertEqual(hobbiesNode.childCount, 2);

  // name
  DEJNode *nameNode = personNode.children[1];
  XCTAssertEqualObjects(nameNode.key, @"name");
  XCTAssertEqualObjects(nameNode.value, @"Alice");
}

#pragma mark - Serialization to JSON

- (void)testStringNodeToJSON
{
  DEJNode *node = [DEJNode nodeWithType:DEJNodeTypeString];
  node.value = @"test";

  id json = [node jsonObject];
  XCTAssertEqualObjects(json, @"test");
}

- (void)testNumberNodeToJSON
{
  DEJNode *node = [DEJNode nodeWithType:DEJNodeTypeNumber];
  node.value = @3.14;

  id json = [node jsonObject];
  XCTAssertEqualObjects(json, @3.14);
}

- (void)testBooleanNodeToJSON
{
  DEJNode *node = [DEJNode nodeWithType:DEJNodeTypeBoolean];
  node.value = @YES;

  id json = [node jsonObject];
  XCTAssertEqualObjects(json, @YES);
}

- (void)testNullNodeToJSON
{
  DEJNode *node = [DEJNode nodeWithType:DEJNodeTypeNull];

  id json = [node jsonObject];
  XCTAssertEqualObjects(json, [NSNull null]);
}

- (void)testObjectNodeToJSON
{
  DEJNode *node = [DEJNode nodeWithType:DEJNodeTypeObject];

  DEJNode *child1 = [DEJNode nodeWithType:DEJNodeTypeString];
  child1.key = @"name";
  child1.value = @"Bob";
  [node addChild:child1];

  DEJNode *child2 = [DEJNode nodeWithType:DEJNodeTypeNumber];
  child2.key = @"age";
  child2.value = @25;
  [node addChild:child2];

  id json = [node jsonObject];
  XCTAssertTrue([json isKindOfClass:[NSDictionary class]]);
  XCTAssertEqualObjects(json[@"name"], @"Bob");
  XCTAssertEqualObjects(json[@"age"], @25);
}

- (void)testArrayNodeToJSON
{
  DEJNode *node = [DEJNode nodeWithType:DEJNodeTypeArray];

  DEJNode *child1 = [DEJNode nodeWithType:DEJNodeTypeNumber];
  child1.value = @1;
  [node addChild:child1];

  DEJNode *child2 = [DEJNode nodeWithType:DEJNodeTypeNumber];
  child2.value = @2;
  [node addChild:child2];

  id json = [node jsonObject];
  XCTAssertTrue([json isKindOfClass:[NSArray class]]);
  NSArray *array = json;
  XCTAssertEqual(array.count, 2);
  XCTAssertEqualObjects(array[0], @1);
  XCTAssertEqualObjects(array[1], @2);
}

#pragma mark - Round-trip Tests

- (void)testRoundTripSimpleObject
{
  NSDictionary *original = @{@"key" : @"value", @"number" : @42};

  DEJNode *node = [DEJNode nodeFromJSONObject:original key:nil];
  id result = [node jsonObject];

  XCTAssertEqualObjects(result, original);
}

- (void)testRoundTripNestedObject
{
  NSDictionary *original =
    @{@"users" : @[ @{@"name" : @"Alice", @"active" : @YES}, @{@"name" : @"Bob", @"active" : @NO} ], @"count" : @2};

  DEJNode *node = [DEJNode nodeFromJSONObject:original key:nil];
  id result = [node jsonObject];

  XCTAssertEqualObjects(result, original);
}

- (void)testRoundTripMixedTypes
{
  NSDictionary *original = @{
    @"string" : @"hello",
    @"number" : @3.14,
    @"integer" : @42,
    @"boolean" : @YES,
    @"null" : [NSNull null],
    @"array" : @[ @1, @2, @3 ],
    @"object" : @ {@"nested" : @"value"}
  };

  DEJNode *node = [DEJNode nodeFromJSONObject:original key:nil];
  id result = [node jsonObject];

  XCTAssertEqualObjects(result, original);
}

#pragma mark - Child Management

- (void)testAddChild
{
  DEJNode *parent = [DEJNode nodeWithType:DEJNodeTypeObject];
  DEJNode *child = [DEJNode nodeWithType:DEJNodeTypeString];
  child.key = @"test";

  [parent addChild:child];

  XCTAssertEqual(parent.childCount, 1);
  XCTAssertEqual(child.parent, parent);
  XCTAssertEqual(parent.children[0], child);
}

- (void)testRemoveChild
{
  DEJNode *parent = [DEJNode nodeWithType:DEJNodeTypeObject];
  DEJNode *child = [DEJNode nodeWithType:DEJNodeTypeString];

  [parent addChild:child];
  [parent removeChild:child];

  XCTAssertEqual(parent.childCount, 0);
  XCTAssertNil(child.parent);
}

- (void)testInsertChildAtIndex
{
  DEJNode *parent = [DEJNode nodeWithType:DEJNodeTypeArray];
  DEJNode *child1 = [DEJNode nodeWithType:DEJNodeTypeNumber];
  child1.value = @1;
  DEJNode *child2 = [DEJNode nodeWithType:DEJNodeTypeNumber];
  child2.value = @2;
  DEJNode *child3 = [DEJNode nodeWithType:DEJNodeTypeNumber];
  child3.value = @3;

  [parent addChild:child1];
  [parent addChild:child3];
  [parent insertChild:child2 atIndex:1];

  XCTAssertEqual(parent.childCount, 3);
  XCTAssertEqual(parent.children[0], child1);
  XCTAssertEqual(parent.children[1], child2);
  XCTAssertEqual(parent.children[2], child3);
}

- (void)testRemoveChildAtIndex
{
  DEJNode *parent = [DEJNode nodeWithType:DEJNodeTypeArray];
  DEJNode *child1 = [DEJNode nodeWithType:DEJNodeTypeNumber];
  child1.value = @1;
  DEJNode *child2 = [DEJNode nodeWithType:DEJNodeTypeNumber];
  child2.value = @2;

  [parent addChild:child1];
  [parent addChild:child2];
  [parent removeChildAtIndex:0];

  XCTAssertEqual(parent.childCount, 1);
  XCTAssertEqual(parent.children[0], child2);
  XCTAssertNil(child1.parent);
}

- (void)testIndexInParent
{
  DEJNode *parent = [DEJNode nodeWithType:DEJNodeTypeArray];
  DEJNode *child1 = [DEJNode nodeWithType:DEJNodeTypeNumber];
  DEJNode *child2 = [DEJNode nodeWithType:DEJNodeTypeNumber];

  [parent addChild:child1];
  [parent addChild:child2];

  XCTAssertEqual(child1.indexInParent, 0);
  XCTAssertEqual(child2.indexInParent, 1);
  XCTAssertEqual(parent.indexInParent, NSNotFound);
}

- (void)testMoveChildBetweenParents
{
  DEJNode *parent1 = [DEJNode nodeWithType:DEJNodeTypeObject];
  DEJNode *parent2 = [DEJNode nodeWithType:DEJNodeTypeObject];
  DEJNode *child = [DEJNode nodeWithType:DEJNodeTypeString];

  [parent1 addChild:child];
  XCTAssertEqual(parent1.childCount, 1);
  XCTAssertEqual(child.parent, parent1);

  [parent2 addChild:child];
  XCTAssertEqual(parent1.childCount, 0);
  XCTAssertEqual(parent2.childCount, 1);
  XCTAssertEqual(child.parent, parent2);
}

#pragma mark - Display

- (void)testDisplayValueString
{
  DEJNode *node = [DEJNode nodeWithType:DEJNodeTypeString];
  node.value = @"test value";

  XCTAssertEqualObjects([node displayValue], @"test value");
}

- (void)testDisplayValueNumber
{
  DEJNode *node = [DEJNode nodeWithType:DEJNodeTypeNumber];
  node.value = @42;

  XCTAssertEqualObjects([node displayValue], @"42");
}

- (void)testDisplayValueBooleanTrue
{
  DEJNode *node = [DEJNode nodeWithType:DEJNodeTypeBoolean];
  node.value = @YES;

  XCTAssertEqualObjects([node displayValue], @"true");
}

- (void)testDisplayValueBooleanFalse
{
  DEJNode *node = [DEJNode nodeWithType:DEJNodeTypeBoolean];
  node.value = @NO;

  XCTAssertEqualObjects([node displayValue], @"false");
}

- (void)testDisplayValueNull
{
  DEJNode *node = [DEJNode nodeWithType:DEJNodeTypeNull];

  XCTAssertEqualObjects([node displayValue], @"null");
}

- (void)testDisplayValueObjectSingle
{
  DEJNode *node = [DEJNode nodeWithType:DEJNodeTypeObject];
  DEJNode *child = [DEJNode nodeWithType:DEJNodeTypeString];
  [node addChild:child];

  XCTAssertEqualObjects([node displayValue], @"1 key");
}

- (void)testDisplayValueObjectMultiple
{
  DEJNode *node = [DEJNode nodeWithType:DEJNodeTypeObject];
  [node addChild:[DEJNode nodeWithType:DEJNodeTypeString]];
  [node addChild:[DEJNode nodeWithType:DEJNodeTypeNumber]];

  XCTAssertEqualObjects([node displayValue], @"2 keys");
}

- (void)testDisplayValueArraySingle
{
  DEJNode *node = [DEJNode nodeWithType:DEJNodeTypeArray];
  [node addChild:[DEJNode nodeWithType:DEJNodeTypeString]];

  XCTAssertEqualObjects([node displayValue], @"1 item");
}

- (void)testDisplayValueArrayMultiple
{
  DEJNode *node = [DEJNode nodeWithType:DEJNodeTypeArray];
  [node addChild:[DEJNode nodeWithType:DEJNodeTypeString]];
  [node addChild:[DEJNode nodeWithType:DEJNodeTypeNumber]];
  [node addChild:[DEJNode nodeWithType:DEJNodeTypeBoolean]];

  XCTAssertEqualObjects([node displayValue], @"3 items");
}

#pragma mark - Expandable

- (void)testIsExpandableWithChildren
{
  DEJNode *node = [DEJNode nodeWithType:DEJNodeTypeObject];
  [node addChild:[DEJNode nodeWithType:DEJNodeTypeString]];

  XCTAssertTrue([node isExpandable]);
}

- (void)testIsExpandableEmptyContainer
{
  DEJNode *node = [DEJNode nodeWithType:DEJNodeTypeObject];

  XCTAssertFalse([node isExpandable]);
}

- (void)testIsExpandableScalar
{
  DEJNode *node = [DEJNode nodeWithType:DEJNodeTypeString];

  XCTAssertFalse([node isExpandable]);
}

#pragma mark - Deep Copy

- (void)testDeepCopyScalar
{
  DEJNode *original = [DEJNode nodeWithType:DEJNodeTypeString];
  original.key = @"test";
  original.value = @"hello";

  DEJNode *copy = [original deepCopy];

  XCTAssertNotEqual(copy, original);
  XCTAssertEqualObjects(copy.key, @"test");
  XCTAssertEqualObjects(copy.value, @"hello");
  XCTAssertEqual(copy.type, DEJNodeTypeString);
  XCTAssertNil(copy.parent);
}

- (void)testDeepCopyContainer
{
  DEJNode *original = [DEJNode nodeWithType:DEJNodeTypeObject];
  original.key = @"root";

  DEJNode *child1 = [DEJNode nodeWithType:DEJNodeTypeString];
  child1.key = @"name";
  child1.value = @"test";
  [original addChild:child1];

  DEJNode *child2 = [DEJNode nodeWithType:DEJNodeTypeNumber];
  child2.key = @"count";
  child2.value = @42;
  [original addChild:child2];

  DEJNode *copy = [original deepCopy];

  XCTAssertNotEqual(copy, original);
  XCTAssertEqualObjects(copy.key, @"root");
  XCTAssertEqual(copy.childCount, 2);
  XCTAssertNil(copy.parent);

  // Children should also be copied
  XCTAssertNotEqual(copy.children[0], original.children[0]);
  XCTAssertEqualObjects(copy.children[0].key, @"name");
  XCTAssertEqualObjects(copy.children[0].value, @"test");
  XCTAssertEqual(copy.children[0].parent, copy);

  XCTAssertNotEqual(copy.children[1], original.children[1]);
  XCTAssertEqualObjects(copy.children[1].key, @"count");
  XCTAssertEqualObjects(copy.children[1].value, @42);
  XCTAssertEqual(copy.children[1].parent, copy);
}

#pragma mark - Type Utilities

- (void)testNodeTypeDisplayString
{
  XCTAssertEqualObjects(DEJNodeTypeDisplayString(DEJNodeTypeObject), @"Object");
  XCTAssertEqualObjects(DEJNodeTypeDisplayString(DEJNodeTypeArray), @"Array");
  XCTAssertEqualObjects(DEJNodeTypeDisplayString(DEJNodeTypeString), @"String");
  XCTAssertEqualObjects(DEJNodeTypeDisplayString(DEJNodeTypeNumber), @"Number");
  XCTAssertEqualObjects(DEJNodeTypeDisplayString(DEJNodeTypeBoolean), @"Boolean");
  XCTAssertEqualObjects(DEJNodeTypeDisplayString(DEJNodeTypeNull), @"Null");
}

- (void)testNodeTypeIsContainer
{
  XCTAssertTrue(DEJNodeTypeIsContainer(DEJNodeTypeObject));
  XCTAssertTrue(DEJNodeTypeIsContainer(DEJNodeTypeArray));
  XCTAssertFalse(DEJNodeTypeIsContainer(DEJNodeTypeString));
  XCTAssertFalse(DEJNodeTypeIsContainer(DEJNodeTypeNumber));
  XCTAssertFalse(DEJNodeTypeIsContainer(DEJNodeTypeBoolean));
  XCTAssertFalse(DEJNodeTypeIsContainer(DEJNodeTypeNull));
}

#pragma mark - Type Conversion

- (void)testConvertStringToNumber
{
  DEJNode *node = [DEJNode nodeWithType:DEJNodeTypeString];
  node.value = @"42";

  [node convertToType:DEJNodeTypeNumber];

  XCTAssertEqual(node.type, DEJNodeTypeNumber);
  XCTAssertEqualObjects(node.value, @42);
}

- (void)testConvertStringToNumberEmpty
{
  DEJNode *node = [DEJNode nodeWithType:DEJNodeTypeString];
  node.value = @"";

  [node convertToType:DEJNodeTypeNumber];

  XCTAssertEqual(node.type, DEJNodeTypeNumber);
  XCTAssertEqualObjects(node.value, @0);
}

- (void)testConvertStringToBoolean
{
  DEJNode *node = [DEJNode nodeWithType:DEJNodeTypeString];
  node.value = @"hello";

  [node convertToType:DEJNodeTypeBoolean];

  XCTAssertEqual(node.type, DEJNodeTypeBoolean);
  XCTAssertEqualObjects(node.value, @YES);
}

- (void)testConvertStringToBooleanFalse
{
  DEJNode *node = [DEJNode nodeWithType:DEJNodeTypeString];
  node.value = @"false";

  [node convertToType:DEJNodeTypeBoolean];

  XCTAssertEqual(node.type, DEJNodeTypeBoolean);
  XCTAssertEqualObjects(node.value, @NO);
}

- (void)testConvertStringToBooleanEmpty
{
  DEJNode *node = [DEJNode nodeWithType:DEJNodeTypeString];
  node.value = @"";

  [node convertToType:DEJNodeTypeBoolean];

  XCTAssertEqual(node.type, DEJNodeTypeBoolean);
  XCTAssertEqualObjects(node.value, @NO);
}

- (void)testConvertNumberToString
{
  DEJNode *node = [DEJNode nodeWithType:DEJNodeTypeNumber];
  node.value = @3.14;

  [node convertToType:DEJNodeTypeString];

  XCTAssertEqual(node.type, DEJNodeTypeString);
  XCTAssertEqualObjects(node.value, @"3.14");
}

- (void)testConvertNumberToBoolean
{
  DEJNode *node = [DEJNode nodeWithType:DEJNodeTypeNumber];
  node.value = @42;

  [node convertToType:DEJNodeTypeBoolean];

  XCTAssertEqual(node.type, DEJNodeTypeBoolean);
  XCTAssertEqualObjects(node.value, @YES);
}

- (void)testConvertNumberToBooleanZero
{
  DEJNode *node = [DEJNode nodeWithType:DEJNodeTypeNumber];
  node.value = @0;

  [node convertToType:DEJNodeTypeBoolean];

  XCTAssertEqual(node.type, DEJNodeTypeBoolean);
  XCTAssertEqualObjects(node.value, @NO);
}

- (void)testConvertBooleanToString
{
  DEJNode *node = [DEJNode nodeWithType:DEJNodeTypeBoolean];
  node.value = @YES;

  [node convertToType:DEJNodeTypeString];

  XCTAssertEqual(node.type, DEJNodeTypeString);
  XCTAssertEqualObjects(node.value, @"true");
}

- (void)testConvertBooleanToNumber
{
  DEJNode *node = [DEJNode nodeWithType:DEJNodeTypeBoolean];
  node.value = @YES;

  [node convertToType:DEJNodeTypeNumber];

  XCTAssertEqual(node.type, DEJNodeTypeNumber);
  XCTAssertEqualObjects(node.value, @1);
}

- (void)testConvertNullToString
{
  DEJNode *node = [DEJNode nodeWithType:DEJNodeTypeNull];

  [node convertToType:DEJNodeTypeString];

  XCTAssertEqual(node.type, DEJNodeTypeString);
  XCTAssertEqualObjects(node.value, @"null");
}

- (void)testConvertNullToNumber
{
  DEJNode *node = [DEJNode nodeWithType:DEJNodeTypeNull];

  [node convertToType:DEJNodeTypeNumber];

  XCTAssertEqual(node.type, DEJNodeTypeNumber);
  XCTAssertEqualObjects(node.value, @0);
}

- (void)testConvertObjectToString
{
  DEJNode *node = [DEJNode nodeWithType:DEJNodeTypeObject];
  DEJNode *child = [DEJNode nodeWithType:DEJNodeTypeString];
  child.key = @"test";
  [node addChild:child];

  [node convertToType:DEJNodeTypeString];

  XCTAssertEqual(node.type, DEJNodeTypeString);
  XCTAssertEqualObjects(node.value, @"{}");
  XCTAssertEqual(node.childCount, 0);
}

- (void)testConvertArrayToString
{
  DEJNode *node = [DEJNode nodeWithType:DEJNodeTypeArray];
  [node addChild:[DEJNode nodeWithType:DEJNodeTypeNumber]];

  [node convertToType:DEJNodeTypeString];

  XCTAssertEqual(node.type, DEJNodeTypeString);
  XCTAssertEqualObjects(node.value, @"[]");
  XCTAssertEqual(node.childCount, 0);
}

- (void)testConvertStringToObject
{
  DEJNode *node = [DEJNode nodeWithType:DEJNodeTypeString];
  node.value = @"hello";

  [node convertToType:DEJNodeTypeObject];

  XCTAssertEqual(node.type, DEJNodeTypeObject);
  XCTAssertEqual(node.childCount, 1);
  XCTAssertEqualObjects(node.children[0].key, @"value");
  XCTAssertEqualObjects(node.children[0].value, @"hello");
}

- (void)testConvertStringToArray
{
  DEJNode *node = [DEJNode nodeWithType:DEJNodeTypeString];
  node.value = @"hello";

  [node convertToType:DEJNodeTypeArray];

  XCTAssertEqual(node.type, DEJNodeTypeArray);
  XCTAssertEqual(node.childCount, 1);
  XCTAssertNil(node.children[0].key);
  XCTAssertEqualObjects(node.children[0].value, @"hello");
}

- (void)testConvertObjectToArray
{
  DEJNode *node = [DEJNode nodeWithType:DEJNodeTypeObject];
  DEJNode *child1 = [DEJNode nodeWithType:DEJNodeTypeString];
  child1.key = @"a";
  child1.value = @"first";
  [node addChild:child1];
  DEJNode *child2 = [DEJNode nodeWithType:DEJNodeTypeNumber];
  child2.key = @"b";
  child2.value = @42;
  [node addChild:child2];

  [node convertToType:DEJNodeTypeArray];

  XCTAssertEqual(node.type, DEJNodeTypeArray);
  XCTAssertEqual(node.childCount, 2);
  // Keys should be cleared for array children
  XCTAssertNil(node.children[0].key);
  XCTAssertNil(node.children[1].key);
  XCTAssertEqualObjects(node.children[0].value, @"first");
  XCTAssertEqualObjects(node.children[1].value, @42);
}

- (void)testConvertArrayToObject
{
  DEJNode *node = [DEJNode nodeWithType:DEJNodeTypeArray];
  DEJNode *child1 = [DEJNode nodeWithType:DEJNodeTypeString];
  child1.value = @"first";
  [node addChild:child1];
  DEJNode *child2 = [DEJNode nodeWithType:DEJNodeTypeNumber];
  child2.value = @42;
  [node addChild:child2];

  [node convertToType:DEJNodeTypeObject];

  XCTAssertEqual(node.type, DEJNodeTypeObject);
  XCTAssertEqual(node.childCount, 2);
  // Children should get index keys
  XCTAssertEqualObjects(node.children[0].key, @"0");
  XCTAssertEqualObjects(node.children[1].key, @"1");
}

- (void)testConvertToSameTypeNoOp
{
  DEJNode *node = [DEJNode nodeWithType:DEJNodeTypeString];
  node.value = @"original";

  [node convertToType:DEJNodeTypeString];

  XCTAssertEqual(node.type, DEJNodeTypeString);
  XCTAssertEqualObjects(node.value, @"original");
}

- (void)testConvertToNull
{
  DEJNode *node = [DEJNode nodeWithType:DEJNodeTypeString];
  node.value = @"hello";

  [node convertToType:DEJNodeTypeNull];

  XCTAssertEqual(node.type, DEJNodeTypeNull);
  XCTAssertNil(node.value);
}

#pragma mark - Editability

- (void)testIsKeyEditableObjectChild
{
  DEJNode *parent = [DEJNode nodeWithType:DEJNodeTypeObject];
  DEJNode *child = [DEJNode nodeWithType:DEJNodeTypeString];
  child.key = @"test";
  [parent addChild:child];

  XCTAssertTrue(child.isKeyEditable);
}

- (void)testIsKeyEditableArrayChild
{
  DEJNode *parent = [DEJNode nodeWithType:DEJNodeTypeArray];
  DEJNode *child = [DEJNode nodeWithType:DEJNodeTypeString];
  [parent addChild:child];

  XCTAssertFalse(child.isKeyEditable);
}

- (void)testIsKeyEditableRootNode
{
  DEJNode *root = [DEJNode nodeWithType:DEJNodeTypeObject];

  XCTAssertFalse(root.isKeyEditable);
}

- (void)testIsValueEditableString
{
  DEJNode *node = [DEJNode nodeWithType:DEJNodeTypeString];

  XCTAssertTrue(node.isValueEditable);
}

- (void)testIsValueEditableNumber
{
  DEJNode *node = [DEJNode nodeWithType:DEJNodeTypeNumber];

  XCTAssertTrue(node.isValueEditable);
}

- (void)testIsValueEditableBoolean
{
  DEJNode *node = [DEJNode nodeWithType:DEJNodeTypeBoolean];

  XCTAssertTrue(node.isValueEditable);
}

- (void)testIsValueEditableNull
{
  DEJNode *node = [DEJNode nodeWithType:DEJNodeTypeNull];

  XCTAssertFalse(node.isValueEditable);
}

- (void)testIsValueEditableObject
{
  DEJNode *node = [DEJNode nodeWithType:DEJNodeTypeObject];

  XCTAssertFalse(node.isValueEditable);
}

- (void)testIsValueEditableArray
{
  DEJNode *node = [DEJNode nodeWithType:DEJNodeTypeArray];

  XCTAssertFalse(node.isValueEditable);
}

#pragma mark - Move Node Tests

- (void)testMoveNodeWithinSameArrayForward
{
  // [A, B, C, D] -> move A to position 3 -> [B, C, A, D]
  DEJNode *array = [DEJNode nodeWithType:DEJNodeTypeArray];

  DEJNode *a = [DEJNode nodeWithType:DEJNodeTypeString];
  a.value = @"A";
  [array addChild:a];

  DEJNode *b = [DEJNode nodeWithType:DEJNodeTypeString];
  b.value = @"B";
  [array addChild:b];

  DEJNode *c = [DEJNode nodeWithType:DEJNodeTypeString];
  c.value = @"C";
  [array addChild:c];

  DEJNode *d = [DEJNode nodeWithType:DEJNodeTypeString];
  d.value = @"D";
  [array addChild:d];

  // Move A to index 3 (between C and D)
  [array moveNode:a toIndex:3];

  XCTAssertEqual(array.childCount, 4);
  XCTAssertEqualObjects(array.children[0].value, @"B");
  XCTAssertEqualObjects(array.children[1].value, @"C");
  XCTAssertEqualObjects(array.children[2].value, @"A");
  XCTAssertEqualObjects(array.children[3].value, @"D");
}

- (void)testMoveNodeWithinSameArrayBackward
{
  // [A, B, C, D] -> move D to position 1 -> [A, D, B, C]
  DEJNode *array = [DEJNode nodeWithType:DEJNodeTypeArray];

  DEJNode *a = [DEJNode nodeWithType:DEJNodeTypeString];
  a.value = @"A";
  [array addChild:a];

  DEJNode *b = [DEJNode nodeWithType:DEJNodeTypeString];
  b.value = @"B";
  [array addChild:b];

  DEJNode *c = [DEJNode nodeWithType:DEJNodeTypeString];
  c.value = @"C";
  [array addChild:c];

  DEJNode *d = [DEJNode nodeWithType:DEJNodeTypeString];
  d.value = @"D";
  [array addChild:d];

  // Move D to index 1 (after A)
  [array moveNode:d toIndex:1];

  XCTAssertEqual(array.childCount, 4);
  XCTAssertEqualObjects(array.children[0].value, @"A");
  XCTAssertEqualObjects(array.children[1].value, @"D");
  XCTAssertEqualObjects(array.children[2].value, @"B");
  XCTAssertEqualObjects(array.children[3].value, @"C");
}

- (void)testMoveNodeToDifferentParent
{
  // Move node from array1 to array2
  DEJNode *array1 = [DEJNode nodeWithType:DEJNodeTypeArray];
  DEJNode *array2 = [DEJNode nodeWithType:DEJNodeTypeArray];

  DEJNode *a = [DEJNode nodeWithType:DEJNodeTypeString];
  a.value = @"A";
  [array1 addChild:a];

  DEJNode *b = [DEJNode nodeWithType:DEJNodeTypeString];
  b.value = @"B";
  [array1 addChild:b];

  DEJNode *c = [DEJNode nodeWithType:DEJNodeTypeString];
  c.value = @"C";
  [array2 addChild:c];

  // Move A to array2
  [array2 moveNode:a toIndex:0];

  XCTAssertEqual(array1.childCount, 1);
  XCTAssertEqualObjects(array1.children[0].value, @"B");

  XCTAssertEqual(array2.childCount, 2);
  XCTAssertEqualObjects(array2.children[0].value, @"A");
  XCTAssertEqualObjects(array2.children[1].value, @"C");

  XCTAssertEqual(a.parent, array2);
}

- (void)testMoveNodeToEnd
{
  DEJNode *array = [DEJNode nodeWithType:DEJNodeTypeArray];

  DEJNode *a = [DEJNode nodeWithType:DEJNodeTypeString];
  a.value = @"A";
  [array addChild:a];

  DEJNode *b = [DEJNode nodeWithType:DEJNodeTypeString];
  b.value = @"B";
  [array addChild:b];

  // Move A to end (index 2, which is clamped to count)
  [array moveNode:a toIndex:100];

  XCTAssertEqual(array.childCount, 2);
  XCTAssertEqualObjects(array.children[0].value, @"B");
  XCTAssertEqualObjects(array.children[1].value, @"A");
}

- (void)testMoveNodeToBeginning
{
  DEJNode *array = [DEJNode nodeWithType:DEJNodeTypeArray];

  DEJNode *a = [DEJNode nodeWithType:DEJNodeTypeString];
  a.value = @"A";
  [array addChild:a];

  DEJNode *b = [DEJNode nodeWithType:DEJNodeTypeString];
  b.value = @"B";
  [array addChild:b];

  // Move B to beginning
  [array moveNode:b toIndex:0];

  XCTAssertEqual(array.childCount, 2);
  XCTAssertEqualObjects(array.children[0].value, @"B");
  XCTAssertEqualObjects(array.children[1].value, @"A");
}

- (void)testMoveNodeFromArrayToObject
{
  DEJNode *array = [DEJNode nodeWithType:DEJNodeTypeArray];
  DEJNode *object = [DEJNode nodeWithType:DEJNodeTypeObject];

  DEJNode *a = [DEJNode nodeWithType:DEJNodeTypeString];
  a.value = @"A";
  [array addChild:a];

  DEJNode *b = [DEJNode nodeWithType:DEJNodeTypeString];
  b.key = @"existing";
  b.value = @"B";
  [object addChild:b];

  // Move A from array to object (key assignment happens at caller level)
  a.key = @"newKey";
  [object moveNode:a toIndex:0];

  XCTAssertEqual(array.childCount, 0);
  XCTAssertEqual(object.childCount, 2);
  XCTAssertEqualObjects(object.children[0].key, @"newKey");
  XCTAssertEqualObjects(object.children[1].key, @"existing");
}

- (void)testMoveNodeSamePosition
{
  // Moving to same position should be a no-op
  DEJNode *array = [DEJNode nodeWithType:DEJNodeTypeArray];

  DEJNode *a = [DEJNode nodeWithType:DEJNodeTypeString];
  a.value = @"A";
  [array addChild:a];

  DEJNode *b = [DEJNode nodeWithType:DEJNodeTypeString];
  b.value = @"B";
  [array addChild:b];

  // Move A to its current position (0)
  [array moveNode:a toIndex:0];

  XCTAssertEqual(array.childCount, 2);
  XCTAssertEqualObjects(array.children[0].value, @"A");
  XCTAssertEqualObjects(array.children[1].value, @"B");
}

- (void)testMoveNilNode
{
  DEJNode *array = [DEJNode nodeWithType:DEJNodeTypeArray];

  DEJNode *a = [DEJNode nodeWithType:DEJNodeTypeString];
  a.value = @"A";
  [array addChild:a];

  // Moving nil should be safe
  [array moveNode:nil toIndex:0];

  XCTAssertEqual(array.childCount, 1);
  XCTAssertEqualObjects(array.children[0].value, @"A");
}

#pragma mark - Move Between Container Types Tests

- (void)testMoveFromObjectToObject
{
  // Moving between different objects is valid (changing parent)
  DEJNode *obj1 = [DEJNode nodeWithType:DEJNodeTypeObject];
  DEJNode *obj2 = [DEJNode nodeWithType:DEJNodeTypeObject];

  DEJNode *child = [DEJNode nodeWithType:DEJNodeTypeString];
  child.key = @"name";
  child.value = @"value";
  [obj1 addChild:child];

  // Move to different parent should succeed
  [obj2 moveNode:child toIndex:0];

  XCTAssertEqual(child.parent, obj2);
  XCTAssertEqual(obj2.childCount, 1ul);
  XCTAssertEqual(obj1.childCount, 0ul);
}

- (void)testMoveFromArrayToArray
{
  // Moving between different arrays is valid (changing parent)
  DEJNode *arr1 = [DEJNode nodeWithType:DEJNodeTypeArray];
  DEJNode *arr2 = [DEJNode nodeWithType:DEJNodeTypeArray];

  DEJNode *child = [DEJNode nodeWithType:DEJNodeTypeString];
  child.value = @"item";
  [arr1 addChild:child];

  // Move to different parent should succeed
  [arr2 moveNode:child toIndex:0];

  XCTAssertEqual(child.parent, arr2);
  XCTAssertEqual(arr2.childCount, 1ul);
  XCTAssertEqual(arr1.childCount, 0ul);
}

- (void)testMoveFromObjectToArray
{
  // Moving from object to array is valid (changing parent)
  DEJNode *obj = [DEJNode nodeWithType:DEJNodeTypeObject];
  DEJNode *arr = [DEJNode nodeWithType:DEJNodeTypeArray];

  DEJNode *child = [DEJNode nodeWithType:DEJNodeTypeString];
  child.key = @"name";
  child.value = @"value";
  [obj addChild:child];

  // Move to different parent type should succeed
  [arr moveNode:child toIndex:0];

  XCTAssertEqual(child.parent, arr);
  XCTAssertEqual(arr.childCount, 1ul);
  XCTAssertEqual(obj.childCount, 0ul);
}

// Note: Reordering within the same Object parent is prevented at the UI layer
// (in DEJOutlineViewController's validateDrop:) because JSON objects are unordered.
// The model layer's moveNode:toIndex: intentionally allows all moves since it's
// a general-purpose operation. The semantic restriction is enforced in the view.

@end
