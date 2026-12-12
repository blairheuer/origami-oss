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

#import <memory>

#import <XCTest/XCTest.h>

#import <Engine/core/engine.h>
#import <EngineBridge/DEEngineBridge.h>

@interface DEEngineBridgeTests : XCTestCase
@end

@implementation DEEngineBridgeTests

- (void)testDoesNotRetainEngine
{
  // Create an engine bridge.
  DEEngineBridge *eb = [DEEngineBridge newForExecution];
  // Grab a weak pointer to the underlying engine.
  std::weak_ptr<diamond::engine::Engine> weakEngine = eb.engine;
  // Confirm we can get the engine while engine bridge exists.
  {
    std::shared_ptr<diamond::engine::Engine> strongEngine = weakEngine.lock();
    XCTAssertNotEqual(strongEngine, nullptr, @"Engine should exist while DEEngineBridge exists.");
  }
  // Release the engine bridge.
  eb = nil;
  // See if the underlying engine still exists.
  {
    std::shared_ptr<diamond::engine::Engine> strongEngine = weakEngine.lock();
    XCTAssertEqual(strongEngine, nullptr, @"Engine should be freed when DEEngineBridge released.");
  }
}

@end
