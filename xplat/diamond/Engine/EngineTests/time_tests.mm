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

#include "../Engine/builtins/time_patch.h"

#include "BuiltinTest.h"

using namespace diamond::engine;

@interface TimeTest : BuiltinTest
@end

@implementation TimeTest

- (Builtin)builtin {
  return Builtin::TIME;
}

- (std::unique_ptr<PatchPrototype>)patchPrototypeImpl {
  return std::make_unique<TimePatch>();
}

- (void)testTimeReturnsEvaluatorExecutionInfo {
  [self setFrameRate:120.];
  [self evaluate];
  Value timeValue = [self getOutputValueForPortTag:TimePatch::Ports::TIME];
  Value frameValue = [self getOutputValueForPortTag:TimePatch::Ports::FRAME];

  XCTAssertEqual(1.0 / 120.0, (Float)timeValue);
  XCTAssertEqual(1, (Integer)frameValue);
}

@end
