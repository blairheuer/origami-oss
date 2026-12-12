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

#import <Utils/NSString+DAdditions.h>

@interface NSStringDAdditionsTests : XCTestCase

@end

@implementation NSStringDAdditionsTests

- (void)testStringFromBytes
{
  // 1. Zero Bytes.
  XCTAssertEqualObjects([NSString stringFromBytes:0], @"0 MB", @"Incorrect size string from bytes.");

  // 2. Anything under 1000 should still be bytes.
  XCTAssertEqualObjects([NSString stringFromBytes:999], @"999 Bytes", @"Incorrect size string from bytes.");

  // 3. 1 KB, no decimals.
  XCTAssertEqualObjects([NSString stringFromBytes:1000], @"1 KB", @"Incorrect size string from bytes.");

  // 4. 1 decimal.
  XCTAssertEqualObjects([NSString stringFromBytes:2700], @"2.7 KB", @"Incorrect size string from bytes.");

  // 5. 2 decimal places.
  XCTAssertEqualObjects([NSString stringFromBytes:2080], @"2.08 KB", @"Incorrect size string from bytes.");

  // 6. Many decimal places.
  XCTAssertEqualObjects([NSString stringFromBytes:5987], @"5.99 KB", @"Incorrect size string from bytes.");

  // 7. Almost a MB.
  XCTAssertEqualObjects([NSString stringFromBytes:999999], @"1000 KB", @"Incorrect size string from bytes.");

  // 8. 1 MB.
  XCTAssertEqualObjects([NSString stringFromBytes:1000000], @"1 MB", @"Incorrect size string from bytes.");

  // 9. No decimals for MBs.
  XCTAssertEqualObjects([NSString stringFromBytes:10000001], @"10 MB", @"Incorrect size string from bytes.");

  // 10. 1 decimal for MBs.
  XCTAssertEqualObjects([NSString stringFromBytes:2700000], @"2.7 MB", @"Incorrect size string from bytes.");

  // 11. 2 decimal places for MBs.
  XCTAssertEqualObjects([NSString stringFromBytes:2080000], @"2.08 MB", @"Incorrect size string from bytes.");

  // 12. Many decimal places for MBs.
  XCTAssertEqualObjects([NSString stringFromBytes:5987654], @"5.99 MB", @"Incorrect size string from bytes.");

  // 13. A big number that should be GB is still MB as the method does not support GB.
  XCTAssertEqualObjects([NSString stringFromBytes:77890000000], @"77890 MB", @"Incorrect size string from bytes.");
}

- (void)testStringHasContent
{
  XCTAssertFalse(@"".hasContentOtherThanWhitespaces, "Empty string '' has no content");

  XCTAssertFalse(@" ".hasContentOtherThanWhitespaces, "space ' ' has no content");

  XCTAssertFalse(@" ".hasContentOtherThanWhitespaces, "tab '  ' has no content");

  XCTAssertFalse(@"         ".hasContentOtherThanWhitespaces, "tab and spaces has no content");

  XCTAssertTrue(@"1".hasContentOtherThanWhitespaces, "'1' has content");

  XCTAssertTrue(@"  . ".hasContentOtherThanWhitespaces, "'  . ' has content");

  NSString *nilString = nil;
  XCTAssertFalse(nilString.hasContentOtherThanWhitespaces, "nil string has no content");
}

@end
