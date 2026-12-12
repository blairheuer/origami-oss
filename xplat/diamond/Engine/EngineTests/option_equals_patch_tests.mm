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

#include "../Engine/builtins/OptionEqualsPatch.h"

#include "BuiltinTest.h"

using namespace diamond::engine;

@interface OptionEqualsPatchTest : BuiltinTest
@end

@implementation OptionEqualsPatchTest

- (Builtin)builtin {
  return Builtin::OPTION_EQUALS;
}

- (std::unique_ptr<PatchPrototype>)patchPrototypeImpl {
  return std::make_unique<OptionEqualsPatch>();
}

- (void)testEquals {
  [self setInputValue:Value((Integer)1.) forPortAtIndex:0];
  [self setInputValue:Value((Integer)1.) forPortAtIndex:1];
  [self setInputValue:Value((Integer)2.) forPortAtIndex:2];
  [self evaluate];

  Value optionValue =
      [self getOutputValueForPortTag:OptionEqualsPatch::Ports::OPTION];
  Value matchedValue =
      [self getOutputValueForPortTag:OptionEqualsPatch::Ports::MATCHED];

  // Should match the 0th option
  XCTAssertEqual(Value((Bool) true), matchedValue);
  XCTAssertEqual(Value((Integer)0), optionValue);
}

- (void)testEqualsWithDifferentTypes {
  [self setInputValue:Value((Float)2.) forPortAtIndex:0];
  [self setInputValue:Value((Integer)1.) forPortAtIndex:1];
  [self setInputValue:Value((Integer)2.) forPortAtIndex:2];
  [self evaluate];

  Value optionValue =
      [self getOutputValueForPortTag:OptionEqualsPatch::Ports::OPTION];
  Value matchedValue =
      [self getOutputValueForPortTag:OptionEqualsPatch::Ports::MATCHED];

  // Should match the 1st option
  XCTAssertEqual(Value((Bool) true), matchedValue);
  XCTAssertEqual(Value((Integer)1), optionValue);
}

- (void)testNotEquals {
  [self setInputValue:Value((Integer)3.) forPortAtIndex:0];
  [self setInputValue:Value((Integer)1.) forPortAtIndex:1];
  [self setInputValue:Value((Integer)2.) forPortAtIndex:2];
  [self evaluate];

  Value optionValue =
      [self getOutputValueForPortTag:OptionEqualsPatch::Ports::OPTION];
  Value matchedValue =
      [self getOutputValueForPortTag:OptionEqualsPatch::Ports::MATCHED];

  // Should not match anything
  XCTAssertEqual(Value((Bool) false), matchedValue);
  XCTAssertEqual(Value((Integer)3), optionValue);
}

@end
