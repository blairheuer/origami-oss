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

#include <chrono>

#include "../Engine/evaluation/EvalFrameState.h"
#include "../Engine/evaluation/MockTimeProvider.h"

using namespace diamond::engine;

@interface EvalFrameStateTests : XCTestCase {
  std::shared_ptr<MockTimeProvider> _mockTimeProvider;
  std::unique_ptr<EvalFrameState> _state;
}
@end

@implementation EvalFrameStateTests

- (void)tearDown {
  _state.reset();
  _mockTimeProvider.reset();
  [super tearDown];
}

#pragma mark - Helper Methods

- (void)setUpMockTimeProviderWithFrameRate:(Float)frameRate {
  _mockTimeProvider = std::make_shared<MockTimeProvider>();
  _state = std::make_unique<EvalFrameState>(_mockTimeProvider);
  _state->setFrameRate(frameRate);
}

- (void)stepAndAdvanceByMilliseconds:(int)ms {
  _mockTimeProvider->advance(std::chrono::milliseconds(ms));
  _state->step();
}

- (void)stepAndAdvanceOneFrame {
  _mockTimeProvider->advanceOneFrame();
  _state->step();
}

- (void)resetMockTimeProviderAndState {
  _mockTimeProvider->reset();
  _state->reset();
}

#pragma mark - Basic Tests

- (void)testInitialState {
  [self setUpMockTimeProviderWithFrameRate:60.0];

  XCTAssertEqual(_state->frameNumber(), 0);
  XCTAssertEqual(_state->frameRate(), 60.0);
  XCTAssertEqual(_state->frameTime(), 0.0);
  XCTAssertEqualWithAccuracy(_state->frameDeltaTime(), 1.0 / 60.0, 0.0001);
}

- (void)testAdvanceOneFrameWithMockTimeProvider {
  [self setUpMockTimeProviderWithFrameRate:60.0];
  Float expectedDelta = 1.0 / 60.0;

  // First step uses frame rate based delta
  _state->step();
  XCTAssertEqual(_state->frameNumber(), 1);

  // Use advanceOneFrame which advances by 1/frameRate seconds
  [self stepAndAdvanceOneFrame];
  XCTAssertEqual(_state->frameNumber(), 2);
  XCTAssertEqualWithAccuracy(_state->frameDeltaTime(), expectedDelta, 0.0001);

  // Change frame rate to 30 FPS and verify advanceOneFrame uses new rate
  _state->setFrameRate(30.0);
  [self stepAndAdvanceOneFrame];
  XCTAssertEqual(_state->frameNumber(), 3);
  XCTAssertEqualWithAccuracy(_state->frameDeltaTime(), 1.0 / 30.0, 0.0001);
}

- (void)testStepIncrementsFrameNumberAndAccumulatesTime {
  [self setUpMockTimeProviderWithFrameRate:1.0];

  [self stepAndAdvanceOneFrame];
  XCTAssertEqual(_state->frameNumber(), 1);
  XCTAssertEqualWithAccuracy(_state->frameTime(), 1.0, 0.0001);

  [self stepAndAdvanceOneFrame];
  XCTAssertEqual(_state->frameNumber(), 2);
  XCTAssertEqualWithAccuracy(_state->frameTime(), 2.0, 0.0001);

  [self stepAndAdvanceOneFrame];
  XCTAssertEqual(_state->frameNumber(), 3);
  XCTAssertEqualWithAccuracy(_state->frameTime(), 3.0, 0.0001);
}

- (void)testReset {
  [self setUpMockTimeProviderWithFrameRate:30.0];

  [self stepAndAdvanceOneFrame];
  [self stepAndAdvanceOneFrame];

  [self resetMockTimeProviderAndState];

  XCTAssertEqual(_state->frameNumber(), 0);
  XCTAssertEqual(_state->frameTime(), 0.0);
  XCTAssertEqual(_state->frameRate(), 30.0);
}

- (void)testSetFrameRateUpdatesDeltaTime {
  [self setUpMockTimeProviderWithFrameRate:30.0];

  XCTAssertEqual(_state->frameRate(), 30.0);

  // Step to get the frame rate based delta time
  [self stepAndAdvanceOneFrame];
  XCTAssertEqualWithAccuracy(_state->frameDeltaTime(), 1.0 / 30.0, 0.0001);

  // Change frame rate and step again to verify delta time updates
  _state->setFrameRate(120.0);
  XCTAssertEqual(_state->frameRate(), 120.0);
  [self stepAndAdvanceOneFrame];
  XCTAssertEqualWithAccuracy(_state->frameDeltaTime(), 1.0 / 120.0, 0.0001);
}

- (void)testFrameTimeAccumulatesCorrectlyOverMultipleSteps {
  [self setUpMockTimeProviderWithFrameRate:10.0];

  for (int i = 0; i < 10; i++) {
    [self stepAndAdvanceOneFrame];
  }

  XCTAssertEqual(_state->frameNumber(), 10);
  XCTAssertEqualWithAccuracy(_state->frameTime(), 1.0, 0.0001);
}

#pragma mark - Mock Time Provider Tests

- (void)testStepWithUseFrameTimeBasedAnimations {
  [self setUpMockTimeProviderWithFrameRate:60.0];
  Float expectedDelta = 1.0 / 60.0;

  // First step uses frame rate based delta (frameNumber_ == 1 case)
  _state->step();
  XCTAssertEqual(_state->frameNumber(), 1);
  XCTAssertEqualWithAccuracy(_state->frameDeltaTime(), expectedDelta, 0.0001);

  // Subsequent steps use actual elapsed time since last step
  [self stepAndAdvanceByMilliseconds:50];
  XCTAssertEqual(_state->frameNumber(), 2);
  XCTAssertEqualWithAccuracy(_state->frameDeltaTime(), 0.05, 0.0001);

  // When paused, frameDeltaTime should be 0 regardless of elapsed time
  _state->setIsPaused(true);
  [self stepAndAdvanceByMilliseconds:30];
  XCTAssertEqual(_state->frameNumber(), 3);
  XCTAssertEqualWithAccuracy(_state->frameDeltaTime(), 0.0, 0.0001);

  // When resuming from pause, uses frame rate based delta (wasPaused_ case)
  _state->setIsPaused(false);
  _state->step();
  XCTAssertEqual(_state->frameNumber(), 4);
  XCTAssertEqualWithAccuracy(_state->frameDeltaTime(), expectedDelta, 0.0001);

  // After resuming, subsequent steps use actual elapsed time again
  [self stepAndAdvanceByMilliseconds:100];
  XCTAssertEqual(_state->frameNumber(), 5);
  XCTAssertEqualWithAccuracy(_state->frameDeltaTime(), 0.1, 0.0001);
}

@end
