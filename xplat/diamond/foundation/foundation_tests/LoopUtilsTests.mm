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

#import <diamond/foundation/LoopUtils.h>

using namespace diamond::engine;

@interface LoopUtilsTests : XCTestCase

@end

@implementation LoopUtilsTests

- (void)testLoopRange {
  const Value value1 = Value(1);
  const Value value2 = Value(2);
  const Value value3 = Value(3);
  const Value value4 = Value(4);
  const Value value5 = Value(5);

  // loop = [1, 2, 3, 4, 5]
  const Loop loop = Loop{value1, value2, value3, value4, value5};

  {
    // Not going beyond size.
    {
      // One value.
      const Loop actualLoop = loopRange(loop, 3, 1);
      const Loop expectedLoop = Loop{value4};
      XCTAssertEqual(actualLoop, expectedLoop, @"actualLoop should be [4]");
    }

    {
      // Some values in the middle.
      const Loop actualLoop = loopRange(loop, 1, 2);
      const Loop expectedLoop = Loop{value2, value3};
      XCTAssertEqual(actualLoop, expectedLoop, @"actualLoop should be [2, 3]");
    }

    {
      // Some values starting on the first one.
      const Loop actualLoop = loopRange(loop, 0, 3);
      const Loop expectedLoop = Loop{value1, value2, value3};
      XCTAssertEqual(
          actualLoop, expectedLoop, @"actualLoop should be [1, 2, 3]");
    }

    {
      // Same loop.
      const Loop actualLoop = loopRange(loop, 0, 5);
      XCTAssertEqual(actualLoop, loop, @"actualLoop should be [1, 2, 3, 4, 5]");
    }

    {
      // A high initial index with a small count.
      const Loop actualLoop = loopRange(loop, 41, 2);
      const Loop expectedLoop = Loop{value2, value3};
      XCTAssertEqual(actualLoop, expectedLoop, @"actualLoop should be [2, 3]");
    }

    {
      // A high initial index.
      const Loop actualLoop = loopRange(loop, 42, 3);
      const Loop expectedLoop = Loop{value3, value4, value5};
      XCTAssertEqual(
          actualLoop, expectedLoop, @"actualLoop should be [3, 4, 5]");
    }

    {
      // A high initial index and a high count.
      const Loop actualLoop = loopRange(loop, 42, 100);
      const Loop expectedLoop = Loop{value3, value4, value5, value1, value2};
      XCTAssertEqual(
          actualLoop, expectedLoop, @"actualLoop should be [3, 4, 5, 1, 2]");
    }
  }

  {
    // Going beyond size.
    {
      // Starting on first element.
      const Loop actualLoop = loopRange(loop, 0, 7);
      XCTAssertEqual(actualLoop, loop, @"actualLoop should be [1, 2, 3, 4, 5]");
    }

    {
      // Starting somewhere in the middle.
      const Loop actualLoop = loopRange(loop, 2, 7);
      const Loop expectedLoop = Loop{value3, value4, value5, value1, value2};
      XCTAssertEqual(
          actualLoop, expectedLoop, @"actualLoop should be [3, 4, 5, 1, 2]");
    }

    {
      // Starting somewhere at the end.
      const Loop actualLoop = loopRange(loop, 4, 3);
      const Loop expectedLoop = Loop{value5, value1, value2};
      XCTAssertEqual(
          actualLoop, expectedLoop, @"actualLoop should be [5, 1, 2]");
    }

    {
      // A big count.
      const Loop actualLoop = loopRange(loop, 2, 45);
      const Loop expectedLoop = Loop{value3, value4, value5, value1, value2};
      XCTAssertEqual(
          actualLoop, expectedLoop, @"actualLoop should be [3, 4, 5, 1, 2]");
    }
  }

  {
    // Starting from other loops.
    {
      // A loop of one.
      const Loop aLoop = {value1};
      const Loop actualLoop = loopRange(aLoop, 0, 5);
      const Loop expectedLoop = Loop{value1};
      XCTAssertEqual(actualLoop, expectedLoop, @"actualLoop should be [1]");
    }

    {
      // A loop of two.
      const Loop aLoop = {value1, value2};
      const Loop actualLoop = loopRange(aLoop, 1, 5);
      const Loop expectedLoop = Loop{value2, value1};
      XCTAssertEqual(actualLoop, expectedLoop, @"actualLoop should be [2, 1]");
    }
  }
}

@end
