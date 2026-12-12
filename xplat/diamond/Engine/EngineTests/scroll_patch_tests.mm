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

#include <diamond/foundation/editor_data.h>
#include <diamond/foundation/spring_solver.h>
#include <diamond/foundation/subtypes.h>
#include <diamond/utils/math.h>
#include "../Engine/builtins/ScrollPatch.h"

#include "BuiltinTest.h"

using namespace diamond::engine;

const float kScrollEpsilon = 0.01f;

@interface ScrollPatchTest : BuiltinTest
@end

@implementation ScrollPatchTest

- (Builtin)builtin {
  return Builtin::SCROLL;
}

- (std::unique_ptr<PatchPrototype>)patchPrototypeImpl {
  return std::make_unique<ScrollPatch>();
}

- (void)testRubberBand {
  float t = 0.0f;
  const float dt = (1.0f / 60.0f);
  const float startingPosition = 100.0f;
  const float startingVelocity = -100.0f;

  SpringSolver2d springSolver = SpringSolver2d(
      UIKitScrollViewRubberBandingTension,
      UIKitScrollViewRubberBandingFriction,
      UIKitScrollViewRubberBandingMass); // Spring Speed: 5, Spring Bounciness:
                                         // 0, Mass: 1
  springSolver.setThreshold(kScrollEpsilon);

  float newVelocity = startingVelocity;
  float newPosition = ScrollPatch::rubberBand(
      t, dt, startingPosition, &newVelocity, &springSolver);

  XCTAssertEqualWithAccuracy(newPosition, 99.20f, kScrollEpsilon);
  XCTAssertEqualWithAccuracy(newVelocity, 181.60f, kScrollEpsilon);

  // 5s is approx. 300 frames, if we haven't stopped rubberbanding by then,
  // something's probably horribly wrong.
  while (t < 5.0f) {
    t += dt;
    newPosition = ScrollPatch::rubberBand(
        t, dt, newPosition, &newVelocity, &springSolver);
  }

  // Test one frame's worth of rubberbanding.
  XCTAssertEqualWithAccuracy(newPosition, 0.0f, kScrollEpsilon);
  XCTAssertEqualWithAccuracy(newVelocity, 0.0f, kScrollEpsilon);

  // If we don't have a velocity or position, neither of those should change.
  newPosition = ScrollPatch::rubberBand(
      0.0f, 0.0f, newPosition, &newVelocity, &springSolver);

  XCTAssertEqualWithAccuracy(newPosition, 0.0f, kScrollEpsilon);
  XCTAssertEqualWithAccuracy(newVelocity, 0.0f, kScrollEpsilon);
}

- (void)testDecay {
  const float deceleration = 0.998f; // Normal deceleration
  const float dt = (1.0f / 60.0f);
  const float startingPosition = 100.0f;
  const float startingVelocity = -100.0f;

  float newVelocity = startingVelocity;
  float newPosition = ScrollPatch::decayScroll(
      dt, startingPosition, &newVelocity, deceleration);

  // Test one frame's worth of decaying.
  XCTAssertEqualWithAccuracy(newPosition, 98.37f, kScrollEpsilon);
  XCTAssertEqualWithAccuracy(newVelocity, -96.72f, kScrollEpsilon);

  // 5s is approx. 300 frames, if we haven't stopped scrolling by then,
  // something's probably horribly wrong.
  float t = 0.0f;
  while (t < 5.0f) {
    t += dt;
    newPosition =
        ScrollPatch::decayScroll(dt, newPosition, &newVelocity, deceleration);
  }

  XCTAssertEqualWithAccuracy(newPosition, 50.10f, kScrollEpsilon);
  XCTAssertEqualWithAccuracy(newVelocity, 0.0f, kScrollEpsilon);

  // If we don't have a velocity or position, neither of those should change.
  newPosition =
      ScrollPatch::decayScroll(dt, newPosition, &newVelocity, deceleration);

  XCTAssertEqualWithAccuracy(newPosition, 50.10f, kScrollEpsilon);
  XCTAssertEqualWithAccuracy(newVelocity, 0.0f, kScrollEpsilon);
}

@end
