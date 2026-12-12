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

#import <Model/DEIdentifierMap.h>

@interface DEIdentifierMapTests : XCTestCase
@end

@implementation DEIdentifierMapTests

#pragma mark - DEComposeIdentifierMaps

- (void)test_composingThreeIdentifierMaps_yieldsTheExpectedValues
{
  DEIdentifierMap timesTwo = ^(DEIdentifier identifier) {
    return identifier * 2;
  };

  DEIdentifierMap plusThree = ^(DEIdentifier identifier) {
    return identifier + 3;
  };

  DEIdentifierMap minusOne = ^(DEIdentifier identifier) {
    return identifier - 1;
  };

  DEIdentifierMap timesTwoPlusThreeMinusOne = DEComposeIdentifierMaps(timesTwo, plusThree, minusOne, nil);
  DEIdentifierMap minusOnePlusThreeTimesTwo = DEComposeIdentifierMaps(minusOne, plusThree, timesTwo, nil);
  DEIdentifierMap minusOneTimesTwo = DEComposeIdentifierMaps(minusOne, timesTwo, nil);

  XCTAssertEqual(16, timesTwoPlusThreeMinusOne(7));
  XCTAssertEqual(18, minusOnePlusThreeTimesTwo(7));
  XCTAssertEqual(12, minusOneTimesTwo(7));
}

@end
