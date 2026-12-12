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

#include <diamond/foundation/Loop.h>
#include <diamond/foundation/value.h>
#include "../Engine/composition/composition.h"

using namespace diamond::engine;

@interface CompositionTests : XCTestCase
@end

@implementation CompositionTests

- (void)testValues {
  // New composition
  auto composition = std::make_unique<Composition>();
  XCTAssertEqual(
      composition->values().size(),
      0,
      @"Composition should have no values initially.");

  // Set values
  auto changedPortIDs = composition->setValues({
      {1001, Value(1)},
      {1002, Value(2)},
  });
  XCTAssertEqual(
      composition->values().size(),
      2,
      @"Composition should have two values after set.");
  XCTAssertEqual(
      composition->values().at(1001),
      Value(1),
      @"Value for 1001 should be set.");
  XCTAssertEqual(
      composition->values().at(1002),
      Value(2),
      @"Value for 1002 should be set.");
  XCTAssertEqual(
      composition->loops().size(),
      2,
      @"Composition should have two loops after set.");
  XCTAssertEqual(
      composition->loops().at(1001),
      Loop{Value(1)},
      @"Loop for 1001 should be set.");
  XCTAssertEqual(
      composition->loops().at(1002),
      Loop{Value(2)},
      @"Loop for 1002 should be set.");
  XCTAssertEqual(changedPortIDs.size(), 2, @"Should have changed two ports.");
  XCTAssertTrue(
      changedPortIDs.contains(1001), @"Should have changed port 1001.");
  XCTAssertTrue(
      changedPortIDs.contains(1002), @"Should have changed port 1002.");

  // Add values with one overwriting and one new
  changedPortIDs = composition->addValues({
      {1002, Value(20)},
      {1003, Value(3)},
  });
  XCTAssertEqual(
      composition->values().size(),
      3,
      @"Composition should have three values after set.");
  XCTAssertEqual(
      composition->values().at(1001),
      Value(1),
      @"Value for 1001 should still be set.");
  XCTAssertEqual(
      composition->values().at(1002),
      Value(20),
      @"Value for 1002 should be updated.");
  XCTAssertEqual(
      composition->values().at(1003),
      Value(3),
      @"Value for 1003 should be set.");
  XCTAssertEqual(
      composition->loops().size(),
      3,
      @"Composition should have three loops after set.");
  XCTAssertEqual(
      composition->loops().at(1001),
      Loop{Value(1)},
      @"Loop for 1001 should still be set.");
  XCTAssertEqual(
      composition->loops().at(1002),
      Loop{Value(20)},
      @"Loop for 1002 should be updated.");
  XCTAssertEqual(
      composition->loops().at(1003),
      Loop{Value(3)},
      @"Loop for 1003 should be set.");
  XCTAssertEqual(changedPortIDs.size(), 2, @"Should have changed two ports.");
  XCTAssertTrue(
      changedPortIDs.contains(1002), @"Should have changed port 1002.");
  XCTAssertTrue(
      changedPortIDs.contains(1003), @"Should have changed port 1003.");

  // Replace value
  changedPortIDs = composition->replaceValue(Value(20), Value(21));
  XCTAssertEqual(
      composition->values().size(),
      3,
      @"Composition should still have three values after replace.");
  XCTAssertEqual(
      composition->values().at(1002),
      Value(21),
      @"Value for 1002 should have been replaced.");
  XCTAssertEqual(
      composition->loops().size(),
      3,
      @"Composition should still have three loops after replace.");
  XCTAssertEqual(
      composition->loops().at(1002),
      Loop{Value(21)},
      @"Loop for 1002 should have been replaced.");
  XCTAssertEqual(changedPortIDs.size(), 1, @"Should have changed one port.");
  XCTAssertTrue(
      changedPortIDs.contains(1002), @"Should have changed port 1002.");

  // Clear value
  changedPortIDs = composition->clearValue(1003);
  XCTAssertEqual(
      composition->values().size(),
      2,
      @"Composition should have two values after clear value.");
  XCTAssertTrue(
      composition->values().find(1003) == composition->values().end(),
      @"Value for 1003 should not exist.");
  XCTAssertEqual(
      composition->loops().size(),
      2,
      @"Composition should have two loops after replace.");
  XCTAssertTrue(
      composition->loops().find(1003) == composition->loops().end(),
      @"Loop for 1003 should not exist.");
  XCTAssertEqual(changedPortIDs.size(), 1, @"Should have changed one port.");
  XCTAssertTrue(
      changedPortIDs.contains(1003), @"Should have changed port 1003.");

  // Clear values
  composition->clearValues();
  XCTAssertEqual(
      composition->values().size(),
      0,
      @"Composition should have no values after clear values.");
  XCTAssertEqual(
      composition->loops().size(),
      0,
      @"Composition should have no loops after clear values.");
}

- (void)testReadStaticLoopOrDefault {
  // Create composition with some values
  auto composition = std::make_unique<Composition>();
  composition->setValues({
      {1001, Value(1)},
      {1002, Value(2)},
  });

  const Loop defaultLoop = Loop{Value(0)};
  XCTAssertEqual(
      composition->readStaticLoopOrDefault(1001, defaultLoop),
      Loop{Value(1)},
      @"Should return loop set for port 1001.");
  XCTAssertEqual(
      composition->readStaticLoopOrDefault(1002, defaultLoop),
      Loop{Value(2)},
      @"Should return loop set for port 1002.");
  XCTAssertEqual(
      composition->readStaticLoopOrDefault(1003, defaultLoop),
      defaultLoop,
      @"Should default loop.");
}

- (void)testSetAndAddValues {
  auto composition = std::make_unique<Composition>();

  // Set initial values.
  composition->setValues({
      {1001, Value(1)},
      {1002, Value(2)},
  });
  XCTAssertEqual(
      composition->values().size(),
      2,
      @"Composition should have two values after set values.");

  // Add additional values to new ports.
  composition->addValues({
      {1003, Value(3)},
      {1004, Value(4)},
  });
  XCTAssertEqual(
      composition->values().size(),
      4,
      @"Composition should have four values after add values to new ports.");

  // Add additional values to existing ports.
  composition->addValues({
      {1001, Value(11)},
      {1003, Value(31)},
  });
  XCTAssertEqual(
      composition->values().size(),
      4,
      @"Composition should still have four values after add values to existing ports.");

  // Add additional values to new and existing ports.
  composition->addValues({
      {1002, Value(21)},
      {1005, Value(5)},
  });
  XCTAssertEqual(
      composition->values().size(),
      5,
      @"Composition should have five values after add values to existing and new ports.");

  // Set values with new ports.
  composition->setValues({
      {1006, Value(6)},
      {1007, Value(7)},
  });
  XCTAssertEqual(
      composition->values().size(),
      2,
      @"Composition should have two values after set values called again.");
}

- (void)testComponentSourceUUID {
  auto composition = std::make_unique<Composition>();
  XCTAssertEqual(
      composition->componentSourceUUID(),
      ComponentReference::SourceUUID::empty());

  const auto componentSourceUUID = ComponentReference::SourceUUID::generate();
  composition->setComponentSourceUUID(componentSourceUUID);
  XCTAssertEqual(composition->componentSourceUUID(), componentSourceUUID);
}

@end
