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

#import <string>

#import <XCTest/XCTest.h>

#import <diamond/utils/vector.h>

using namespace diamond::vector;

@interface VectorUtilsTests : XCTestCase

@end

@implementation VectorUtilsTests

- (void)test_indexOfElementRepeated {
  const auto index = indexOf({4, 5, 6, 7, 8, 5, 2, 9, 6}, 5);
  XCTAssertTrue(index == 1);
}

- (void)test_lastIndexOfElementRepeated {
  const auto index = lastIndexOf({4, 5, 6, 7, 8, 5, 2, 9, 6}, 5);
  XCTAssertTrue(index == 5);
}

- (void)test_lastIndexOfFirst {
  const auto index = lastIndexOf({4, 5, 6, 7, 8, 5, 2, 9, 6}, 4);
  XCTAssertTrue(index == 0);
}

- (void)test_indexOfAllEqual {
  const auto index = indexOf({1, 1, 1, 1, 1}, 1);
  XCTAssertTrue(index == 0);
}

- (void)test_lastIndexOfAllEqual {
  const auto index = lastIndexOf({1, 1, 1, 1, 1}, 1);
  XCTAssertTrue(index == 4);
}

- (void)test_indexOfDoesntExist {
  const auto index = indexOf({1, 2, 3, 4}, 5);
  XCTAssertTrue(index == -1);
}

- (void)test_lastIndexOfDoesntExist {
  const auto index = lastIndexOf({1, 2, 3, 4}, 5);
  XCTAssertTrue(index == -1);
}

- (void)test_indexOfEmpty {
  const auto index = indexOf({}, 5);
  XCTAssertTrue(index == -1);
}

- (void)test_lastIndexOfEmpty {
  const auto index = lastIndexOf({}, 5);
  XCTAssertTrue(index == -1);
}

- (void)test_allEqualsTrue {
  XCTAssertTrue(allEquals({1, 1, 1, 1, 1}, 1));
}

- (void)test_allEqualsFalse {
  XCTAssertFalse(allEquals({4, 5, 6, 7, 8, 5, 2, 9, 6}, 5));
}

- (void)test_allEqualsEmpty {
  XCTAssertTrue(allEquals({}, 1));
}

// Inspiration for these tests from:
// https://developer.mozilla.org/en-US/docs/Web/JavaScript/Reference/Global_Objects/Array/slice
- (void)test_SliceBasic {
  std::vector<std::string> animals = {
      "ant", "bison", "camel", "duck", "elephant"};

  std::vector<std::string> ex1 = {"camel", "duck", "elephant"};
  XCTAssertEqual(
      slice(animals, 2),
      ex1,
      @"slice(animals, 2) must be {camel, duck, elephant}");

  std::vector<std::string> ex2 = {"camel", "duck"};
  XCTAssertEqual(
      slice(animals, 2, 4), ex2, @"slice(animals, 2, 4) must be {camel, duck}");

  std::vector<std::string> ex3 = {"bison", "camel", "duck", "elephant"};
  XCTAssertEqual(
      slice(animals, 1, 5),
      ex3,
      @"slice(animals, 1, 5) must be {bison, camel, duck, elephant}");
}

- (void)test_SliceNoParams {
  std::vector<std::string> animals = {
      "ant", "bison", "camel", "duck", "elephant"};
  XCTAssertEqual(
      slice(animals),
      animals,
      @"slice(animals) must be the exact same as animals");
}

- (void)test_SliceNegativeValues {
  std::vector<std::string> animals = {
      "ant", "bison", "camel", "duck", "elephant"};

  std::vector<std::string> ex4 = {"duck", "elephant"};
  XCTAssertEqual(
      slice(animals, -2), ex4, @"slice(animals, -2) must be {duck, elephant}");

  std::vector<std::string> ex5 = {"camel", "duck"};
  XCTAssertEqual(
      slice(animals, 2, -1),
      ex5,
      @"slice(animals, 2, -1) must be {camel, duck}");

  std::vector<std::string> ex6 = {"duck"};
  XCTAssertEqual(
      slice(animals, -2, -1), ex6, @"slice(animals, -2, -1) must be {duck}");
}

- (void)test_SliceReturnsEmpty {
  std::vector<std::string> animals = {
      "ant", "bison", "camel", "duck", "elephant"};
  std::vector<std::string> empty = {};
  // Out of bounds must be empty
  XCTAssertEqual(
      slice(animals, 100), empty, @"slice(animals, 100) must be empty");
  // Same start and end must be empty
  XCTAssertEqual(
      slice(animals, 1, 1), empty, @"slice(animals, 1, 1) must be empty");
  // Start is bigger than end, must be empty
  XCTAssertEqual(
      slice(animals, 3, 2), empty, @"slice(animals, 3, 2) must be empty");
  // Start is bigger than end (normalized as they are negative) must be empty
  XCTAssertEqual(
      slice(animals, -2, -3), empty, @"slice(animals, -2, -3) must be empty");
}

- (void)test_SliceEmpty {
  std::vector<std::string> animals = {};
  std::vector<std::string> empty = {};
  XCTAssertEqual(slice(animals, 1), empty, @"slice(animals, 1) must be empty");
}

@end
