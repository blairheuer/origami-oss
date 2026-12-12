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

#include "../Engine/builtins/makevec.h"

#include "BuiltinTest.h"

using namespace diamond::engine;

#pragma mark - MakeVec2Test

@interface MakeVec2Test : BuiltinTest
@end

@implementation MakeVec2Test

- (Builtin)builtin {
  return Builtin::MAKE_VEC2;
}

- (std::unique_ptr<PatchPrototype>)patchPrototypeImpl {
  return std::make_unique<MakeVec2Patch>();
}

- (void)testVec2HoldsValues {
  [self setInputValue:Value(1.0) forPortTag:MakeVec2Patch::Ports::X];
  [self setInputValue:Value(2.0) forPortTag:MakeVec2Patch::Ports::Y];

  [self evaluate];
  // This now works with dimension types by default
  DimensionVec2 outputValue =
      [self getOutputValueForPortTag:MakeVec2Patch::Ports::VALUE];

  XCTAssertEqual(1.0, outputValue.x.asScalar());
  XCTAssertEqual(2.0, outputValue.y.asScalar());
}

@end

#pragma mark - MakeVec3Test

@interface MakeVec3Test : BuiltinTest
@end

@implementation MakeVec3Test

- (Builtin)builtin {
  return Builtin::MAKE_VEC3;
}

- (std::unique_ptr<PatchPrototype>)patchPrototypeImpl {
  return std::make_unique<MakeVec3Patch>();
}

- (void)testVec3HoldsValues {
  [self setInputValue:Value(1.0) forPortTag:MakeVec3Patch::Ports::X];
  [self setInputValue:Value(2.0) forPortTag:MakeVec3Patch::Ports::Y];
  [self setInputValue:Value(3.0) forPortTag:MakeVec3Patch::Ports::Z];

  [self evaluate];
  FloatVec3 outputValue =
      [self getOutputValueForPortTag:MakeVec3Patch::Ports::VALUE];

  XCTAssertEqual(1.0, outputValue.x);
  XCTAssertEqual(2.0, outputValue.y);
  XCTAssertEqual(3.0, outputValue.z);
}

@end

#pragma mark - MakeVec4Test

@interface MakeVec4Test : BuiltinTest
@end

@implementation MakeVec4Test

- (Builtin)builtin {
  return Builtin::MAKE_VEC4;
}

- (std::unique_ptr<PatchPrototype>)patchPrototypeImpl {
  return std::make_unique<MakeVec4Patch>();
}

- (void)testVec4HoldsValues {
  [self setInputValue:Value(1.0) forPortTag:MakeVec4Patch::Ports::X];
  [self setInputValue:Value(2.0) forPortTag:MakeVec4Patch::Ports::Y];
  [self setInputValue:Value(3.0) forPortTag:MakeVec4Patch::Ports::Z];
  [self setInputValue:Value(4.0) forPortTag:MakeVec4Patch::Ports::W];

  [self evaluate];
  FloatVec4 outputValue =
      [self getOutputValueForPortTag:MakeVec4Patch::Ports::VALUE];

  XCTAssertEqual(1.0, outputValue.x);
  XCTAssertEqual(2.0, outputValue.y);
  XCTAssertEqual(3.0, outputValue.z);
  XCTAssertEqual(4.0, outputValue.w);
}

@end
