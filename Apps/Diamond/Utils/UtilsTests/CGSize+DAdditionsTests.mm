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

#import <Utils/CGGeometry+DAdditions.h>

@interface CGSizeDAdditionsTests : XCTestCase

@end

@implementation CGSizeDAdditionsTests

- (void)testCGSizeRotate
{
  XCTAssertTrue(CGSizeEqualToSize(CGSizeRotate(CGSizeMake(100, 200)), CGSizeMake(200, 100)));
}

- (void)testCGSizeEqualToSizeWithTolerance
{
  // Tolerance=.1, each value same, expected True
  XCTAssertTrue(CGSizeEqualToSizeWithTolerance(CGSizeMake(1, 1), CGSizeMake(1, 1), .1));

  // Tolerance=.1, each value +.01, expected True
  XCTAssertTrue(CGSizeEqualToSizeWithTolerance(CGSizeMake(1.01, 1), CGSizeMake(1, 1), .1));
  XCTAssertTrue(CGSizeEqualToSizeWithTolerance(CGSizeMake(1, 1.01), CGSizeMake(1, 1), .1));
  XCTAssertTrue(CGSizeEqualToSizeWithTolerance(CGSizeMake(1, 1), CGSizeMake(1.01, 1), .1));
  XCTAssertTrue(CGSizeEqualToSizeWithTolerance(CGSizeMake(1, 1), CGSizeMake(1, 1.01), .1));

  // Tolerance=.1, each value -.01, expected True
  XCTAssertTrue(CGSizeEqualToSizeWithTolerance(CGSizeMake(.99, 1), CGSizeMake(1, 1), .1));
  XCTAssertTrue(CGSizeEqualToSizeWithTolerance(CGSizeMake(1, .99), CGSizeMake(1, 1), .1));
  XCTAssertTrue(CGSizeEqualToSizeWithTolerance(CGSizeMake(1, 1), CGSizeMake(.99, 1), .1));
  XCTAssertTrue(CGSizeEqualToSizeWithTolerance(CGSizeMake(1, 1), CGSizeMake(1, .99), .1));

  // Tolerance=.01, each value +.1, expected False
  XCTAssertFalse(CGSizeEqualToSizeWithTolerance(CGSizeMake(1.1, 1), CGSizeMake(1, 1), .01));
  XCTAssertFalse(CGSizeEqualToSizeWithTolerance(CGSizeMake(1, 1.1), CGSizeMake(1, 1), .01));
  XCTAssertFalse(CGSizeEqualToSizeWithTolerance(CGSizeMake(1, 1), CGSizeMake(1.1, 1), .01));
  XCTAssertFalse(CGSizeEqualToSizeWithTolerance(CGSizeMake(1, 1), CGSizeMake(1, 1.1), .01));

  // Tolerance=.01, each value -.1, expected False
  XCTAssertFalse(CGSizeEqualToSizeWithTolerance(CGSizeMake(.9, 1), CGSizeMake(1, 1), .01));
  XCTAssertFalse(CGSizeEqualToSizeWithTolerance(CGSizeMake(1, .9), CGSizeMake(1, 1), .01));
  XCTAssertFalse(CGSizeEqualToSizeWithTolerance(CGSizeMake(1, 1), CGSizeMake(.9, 1), .01));
  XCTAssertFalse(CGSizeEqualToSizeWithTolerance(CGSizeMake(1, 1), CGSizeMake(1, .9), .01));

  // Tolerance=.1, each value +1, expected False
  XCTAssertFalse(CGSizeEqualToSizeWithTolerance(CGSizeMake(2, 1), CGSizeMake(1, 1), .1));
  XCTAssertFalse(CGSizeEqualToSizeWithTolerance(CGSizeMake(1, 2), CGSizeMake(1, 1), .1));
  XCTAssertFalse(CGSizeEqualToSizeWithTolerance(CGSizeMake(1, 1), CGSizeMake(2, 1), .1));
  XCTAssertFalse(CGSizeEqualToSizeWithTolerance(CGSizeMake(1, 1), CGSizeMake(1, 2), .1));

  // Tolerance=.1, each value -1, expected False
  XCTAssertFalse(CGSizeEqualToSizeWithTolerance(CGSizeMake(1, 2), CGSizeMake(2, 2), .1));
  XCTAssertFalse(CGSizeEqualToSizeWithTolerance(CGSizeMake(2, 1), CGSizeMake(2, 2), .1));
  XCTAssertFalse(CGSizeEqualToSizeWithTolerance(CGSizeMake(2, 2), CGSizeMake(1, 2), .1));
  XCTAssertFalse(CGSizeEqualToSizeWithTolerance(CGSizeMake(2, 2), CGSizeMake(2, 1), .1));
}

- (void)testCGSizeScale
{
  XCTAssertTrue(CGSizeEqualToSize(CGSizeScale(CGSizeMake(100, 200), 2.), CGSizeMake(200, 400)));
  XCTAssertTrue(CGSizeEqualToSize(CGSizeScale(CGSizeMake(100, 200), .5), CGSizeMake(50, 100)));
}

@end
