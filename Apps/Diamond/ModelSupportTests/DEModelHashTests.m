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

#import <ModelSupport/DEModelHash.h>

@interface DEModelHashTests : XCTestCase
@end

@implementation DEModelHashTests

- (void)testSignedZeroHashesMatch
{
  XCTAssertEqual(DEModelHashFloat(0.0f), DEModelHashFloat(-0.0f));
  XCTAssertEqual(DEModelHashDouble(0.0), DEModelHashDouble(-0.0));
  XCTAssertEqual(DEModelHashCGFloat(0.0), DEModelHashCGFloat(-0.0));
}

- (void)testCompoundValuesHashEveryComponent
{
  XCTAssertNotEqual(DEModelHashRange(NSMakeRange(1, 2)), DEModelHashRange(NSMakeRange(1, 3)));
  XCTAssertNotEqual(DEModelHashPoint(CGPointMake(1, 2)), DEModelHashPoint(CGPointMake(1, 3)));
  XCTAssertNotEqual(DEModelHashSize(CGSizeMake(1, 2)), DEModelHashSize(CGSizeMake(1, 3)));
  XCTAssertNotEqual(DEModelHashRect(CGRectMake(1, 2, 3, 4)), DEModelHashRect(CGRectMake(1, 2, 3, 5)));
}

- (void)testSelectorHashUsesSelectorIdentity
{
  XCTAssertEqual(DEModelHashSelector(@selector(description)), DEModelHashSelector(@selector(description)));
  XCTAssertNotEqual(DEModelHashSelector(@selector(description)), DEModelHashSelector(@selector(hash)));
}

@end
