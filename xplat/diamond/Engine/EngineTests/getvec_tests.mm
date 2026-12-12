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

#include "../Engine/builtins/getvec.h"

#include "BuiltinTest.h"

using namespace diamond::engine;

#pragma mark - GetVec2Test

@interface GetVec2Test : BuiltinTest
@end

@implementation GetVec2Test

- (Builtin)builtin {
  return Builtin::GET_VEC2;
}

- (std::unique_ptr<PatchPrototype>)patchPrototypeImpl {
  return std::make_unique<GetVec2Patch>();
}

- (void)testVec2HoldsValues {
  [self setInputValue:Value((FloatVec2){1.0, 2.0})
           forPortTag:GetVec2Patch::Ports::VALUE];

  [self evaluate];
  Float outputX = [self getOutputValueForPortTag:GetVec2Patch::Ports::X];
  Float outputY = [self getOutputValueForPortTag:GetVec2Patch::Ports::Y];

  XCTAssertEqual(1.0, outputX);
  XCTAssertEqual(2.0, outputY);
}

@end

#pragma mark - GetVec3Test

@interface GetVec3Test : BuiltinTest
@end

@implementation GetVec3Test

- (Builtin)builtin {
  return Builtin::GET_VEC3;
}

- (std::unique_ptr<PatchPrototype>)patchPrototypeImpl {
  return std::make_unique<GetVec3Patch>();
}

- (void)testVec3HoldsValues {
  [self setInputValue:Value((FloatVec3){1.0, 2.0, 3.0})
           forPortTag:GetVec3Patch::Ports::VALUE];

  [self evaluate];
  Float outputX = [self getOutputValueForPortTag:GetVec3Patch::Ports::X];
  Float outputY = [self getOutputValueForPortTag:GetVec3Patch::Ports::Y];
  Float outputZ = [self getOutputValueForPortTag:GetVec3Patch::Ports::Z];

  XCTAssertEqual(1.0, outputX);
  XCTAssertEqual(2.0, outputY);
  XCTAssertEqual(3.0, outputZ);
}

@end

#pragma mark - GetVec4Test

@interface GetVec4Test : BuiltinTest
@end

@implementation GetVec4Test

- (Builtin)builtin {
  return Builtin::GET_VEC4;
}

- (std::unique_ptr<PatchPrototype>)patchPrototypeImpl {
  return std::make_unique<GetVec4Patch>();
}

- (void)testVec4HoldsValues {
  [self setInputValue:Value((FloatVec4){1.0, 2.0, 3.0, 4.0})
           forPortTag:GetVec4Patch::Ports::VALUE];

  [self evaluate];
  Float outputX = [self getOutputValueForPortTag:GetVec4Patch::Ports::X];
  Float outputY = [self getOutputValueForPortTag:GetVec4Patch::Ports::Y];
  Float outputZ = [self getOutputValueForPortTag:GetVec4Patch::Ports::Z];
  Float outputW = [self getOutputValueForPortTag:GetVec4Patch::Ports::W];

  XCTAssertEqual(1.0, outputX);
  XCTAssertEqual(2.0, outputY);
  XCTAssertEqual(3.0, outputZ);
  XCTAssertEqual(4.0, outputW);
}

@end
