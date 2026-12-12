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

#import <diamond/utils/map_queue.h>

using namespace diamond;

@interface MapQueueTests : XCTestCase

@end

@implementation MapQueueTests

- (void)test_size {
  map_queue<std::string, int> m;
  m.push("tens", 10);
  m.push("tens", 20);
  m.push("hundreds", 200);
  m.push("tens", 30);
  m.push("hundreds", 100);
  XCTAssertEqual(m.size(), 2);
}

- (void)test_contentQueue {
  map_queue<std::string, int> m;
  m.push("tens", 10);
  m.push("tens", 20);
  m.push("hundreds", 200);
  m.push("tens", 30);
  m.push("hundreds", 100);

  std::vector<int> tens = {10, 20, 30};
  std::vector<int> hundreds = {200, 100};

  for (auto const& [key, val] : m) {
    if (key == "tens") {
      XCTAssertEqual(val, tens);
    } else if (key == "hundreds") {
      XCTAssertEqual(val, hundreds);
    } else {
      XCTAssertTrue(false, "Undefined key: %s", key.c_str());
    }
  }
}

@end
