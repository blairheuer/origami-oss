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

#import <Utils/NSString+DUniqueString.h>

@interface NSStringDUniqueStringTests : XCTestCase

@end

@implementation NSStringDUniqueStringTests

- (void)testUniqueNameForPrefixWithListOfCurrentNamesAndAllowingCopies
{
  NSString *testMe = @"test me";

  // E1. Without an existing array of names.

  // 1. Rename once.
  NSString *renamedString = [NSString uniqueNameForPrefix:testMe currentNames:@[] allowCopies:YES];
  XCTAssertEqualObjects(renamedString, [testMe stringByAppendingString:@" Copy"], @"did not append ` Copy`");

  // 2. Rename twice.
  renamedString = [NSString uniqueNameForPrefix:renamedString currentNames:@[] allowCopies:YES];
  XCTAssertEqualObjects(
    renamedString, [testMe stringByAppendingString:@" Copy 2"], @"did not rename to `Group Copy 2`");

  // 3. Rename again.
  renamedString = [NSString uniqueNameForPrefix:renamedString currentNames:@[] allowCopies:YES];
  XCTAssertEqualObjects(
    renamedString, [testMe stringByAppendingString:@" Copy 3"], @"did not rename to `Group Copy 3`");

  // 4. Rename one more time.
  renamedString = [NSString uniqueNameForPrefix:renamedString currentNames:@[] allowCopies:YES];
  XCTAssertEqualObjects(
    renamedString, [testMe stringByAppendingString:@" Copy 4"], @"did not rename to `Group Copy 4`");

  // 5. Rename a layer with the word Copy on it.
  testMe = @"Copy";
  renamedString = [NSString uniqueNameForPrefix:testMe currentNames:@[] allowCopies:YES];
  XCTAssertEqualObjects(renamedString, @"Copy Copy", @"did not rename to `Copy Copy`");

  // 6. Rename a layer ending in "Copy -1".
  testMe = @"Copy -1";
  renamedString = [NSString uniqueNameForPrefix:testMe currentNames:@[] allowCopies:YES];
  XCTAssertEqualObjects(renamedString, @"Copy -1 Copy", @"did not rename to `Copy -1 Copy`");

  // 9. Rename a layer ending in "Copy xxx" where xxx is not a valid number representation.
  testMe = @"My layer Copy two";
  renamedString = [NSString uniqueNameForPrefix:testMe currentNames:@[] allowCopies:YES];
  XCTAssertEqualObjects(renamedString, @"My layer Copy two Copy", @"did not rename to `My layer Copy two Copy`");

  // E2. Passing an existing array of names.

  // 10. New name won't be in the list.
  NSMutableArray *currentNames = [[NSMutableArray alloc] initWithArray:@[ @"one", @"two", @"three" ]];
  testMe = @"two";
  renamedString = [NSString uniqueNameForPrefix:testMe currentNames:currentNames allowCopies:YES];
  XCTAssertEqualObjects(renamedString, @"two Copy", @"did not rename to `two Copy`");

  // 11. New name is in the list but has no counter yet.
  [currentNames addObject:renamedString]; // [@"one", @"two", @"three", @"two Copy"]
  testMe = @"two";
  renamedString = [NSString uniqueNameForPrefix:testMe currentNames:currentNames allowCopies:YES];
  XCTAssertEqualObjects(renamedString, @"two Copy 2", @"did not rename to `two Copy 2`");

  // 12. Duplicate an existing copy.
  [currentNames addObject:renamedString]; // [@"one", @"two", @"three", @"two Copy", @"two Copy 2"]
  testMe = @"two Copy";
  renamedString = [NSString uniqueNameForPrefix:testMe currentNames:currentNames allowCopies:YES];
  XCTAssertEqualObjects(renamedString, @"two Copy 3", @"did not rename to `two Copy 3`");

  // 13. Duplicate an existing copy but should take the first available indexed copy name.
  [currentNames addObject:renamedString]; // [@"one", @"two", @"three", @"two Copy", @"two Copy 2", @"two Copy 3"]
  [currentNames
    addObject:@"two Copy 4"]; // [@"one", @"two", @"three", @"two Copy", @"two Copy 2", @"two Copy 3", @"two Copy 4"]
  [currentNames removeObject:@"two Copy 3"]; // [@"one", @"two", @"three", @"two Copy", @"two Copy 2", @"two Copy 4"]
  testMe = @"two";
  renamedString = [NSString uniqueNameForPrefix:testMe currentNames:currentNames allowCopies:YES];
  XCTAssertEqualObjects(renamedString, @"two Copy 3", @"did not rename to `two Copy 3`");
}

@end
