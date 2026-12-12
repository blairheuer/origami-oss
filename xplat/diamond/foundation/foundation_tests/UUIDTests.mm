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

#import <string>

#import <diamond/foundation/UUID.h>

using namespace diamond::engine;

@interface UUIDTests : XCTestCase
@end

@implementation UUIDTests

- (void)testUUID {
  const auto uuid1 = UUID::generate();
  const auto uuid2 = UUID::generate();
  XCTAssert(std::string(uuid1).length() > 0);
  XCTAssert(std::string(uuid2).length() > 0);
  XCTAssertNotEqual(uuid1, uuid2);
  XCTAssertFalse(uuid1.isEmpty());
  XCTAssertFalse(uuid2.isEmpty());

  const auto uuid3 = UUID(std::string(uuid1));
  XCTAssert(std::string(uuid3).length() > 0);
  XCTAssertEqual(uuid1, uuid3);
  XCTAssertFalse(uuid3.isEmpty());

  const auto uuid4 = UUID::empty();
  XCTAssert(std::string(uuid4).length() == 0);
  XCTAssertTrue(uuid4.isEmpty());
}

@end
