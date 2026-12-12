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

#include <diamond/foundation/pop_extras.h>
#include "../Engine/builtins/BouncyConverterPatch.h"
#include "../Engine/builtins/BouncyPatch.h"

#include "BuiltinTest.h"

using namespace diamond::engine;

@interface BouncyAnimationTest : BuiltinTest
@end

@implementation BouncyAnimationTest

- (Builtin)builtin {
  return Builtin::BOUNCY;
}

- (std::unique_ptr<PatchPrototype>)patchPrototypeImpl {
  return std::make_unique<BouncyPatch>();
}

- (void)testConversion {
  Float tension;
  Float friction;
  convertSpeedAndBouncinessToFrictionAndTension(12, 4, friction, tension);
  XCTAssertEqualWithAccuracy(tension, 342.10058823529414, 0.00001);
  XCTAssertEqualWithAccuracy(friction, 30.486979648244255, 0.00001);

  convertSpeedAndBouncinessToFrictionAndTension(3, 0, friction, tension);
  XCTAssertEqualWithAccuracy(tension, 150.93264705882353, 0.00001);
  XCTAssertEqualWithAccuracy(friction, 21.435387287591595, 0.00001);
}

@end
