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

#include "../Engine/builtins/math_operators.h"
#include "../Engine/builtins/math_patch.h"

#include "BuiltinTest.h"

using namespace diamond::engine;

#pragma mark - Plus

class MathPatchPlus : public MathPatch<plus_op> {
 public:
  MathPatchPlus() : MathPatch(Builtin::ADDITION, "+") {}
};

@interface AdditionTest : BuiltinTest
@end

@implementation AdditionTest

- (Builtin)builtin {
  return Builtin::ADDITION;
}

- (std::unique_ptr<PatchPrototype>)patchPrototypeImpl {
  return std::make_unique<MathPatchPlus>();
}

- (void)testAdditionOperatorWritesSumWithBool {
  [self setInputValue:Bool{true} forPortAtIndex:0];
  [self setInputValue:Bool{false} forPortAtIndex:1];

  [self evaluate];

  Bool outputValue = [self getOutputValueForPortTag:MathPatchPlus::RESULT];

  Bool expected = Bool{true};
  XCTAssertEqual(expected, outputValue);
}

- (void)testAdditionOperatorWritesSumWithFloat {
  [self setInputValue:Float{1} forPortAtIndex:0];
  [self setInputValue:Float{2} forPortAtIndex:1];

  [self evaluate];

  Float outputValue = [self getOutputValueForPortTag:MathPatchPlus::RESULT];
  Float expected = 3.0;
  XCTAssertEqual(expected, outputValue);
}

// TODO: support variant types in tests
// TEST_F(AdditionTest, AdditionOperatorWritesSumWithFloatVec3)
// {
// setInputValueForPortAtIndex(0, FloatVec3{1, 2, 3});
// setInputValueForPortAtIndex(1, FloatVec3{4, 5, 6});
// doEvaluation();
//
// FloatVec3 outputValue = getOutputValue(MathPatchPlus::RESULT);
// FloatVec3 expected = FloatVec3{5, 7, 9};
// XCTAssertEqual(expected, outputValue);
// }

@end

#pragma mark - Times

class MathPatchTimes : public MathPatch<mult_op> {
 public:
  MathPatchTimes() : MathPatch(Builtin::MULTIPLICATION, "*") {}
};

@interface TimesTest : BuiltinTest
@end

@implementation TimesTest

- (Builtin)builtin {
  return Builtin::MULTIPLICATION;
}

- (std::unique_ptr<PatchPrototype>)patchPrototypeImpl {
  return std::make_unique<MathPatchTimes>();
}

- (void)testTimesOperatorWritesProductWithInteger {
  [self setInputValue:Integer{12} forPortAtIndex:0];
  [self setInputValue:Integer{19} forPortAtIndex:1];
  [self evaluate];

  Integer outputValue = [self getOutputValueForPortTag:MathPatchTimes::RESULT];
  Integer expected = Integer{228};
  XCTAssertEqual(expected, outputValue);
}

// TEST_F(TimesTest, TimesOperatorWritesProductWithFloatVec2)
// {
// setInputValueForPortAtIndex(0, FloatVec4{10, 10});
// setInputValueForPortAtIndex(1, FloatVec4{1, 2});
// doEvaluation();
//
// FloatVec4 outputValue = getOutputValue(MathPatchTimes::RESULT);
// FloatVec4 expected = FloatVec4{10, 20};
// XCTAssertEqual(expected, outputValue);
// }
//
// TEST_F(TimesTest, TimesOperatorWritesProductWithFloatVec4)
// {
// setInputValueForPortAtIndex(0, FloatVec4{1, 2, 3, 4});
// setInputValueForPortAtIndex(1, FloatVec4{1, 2, 3, 4});
// doEvaluation();
//
// FloatVec4 outputValue = getOutputValue(MathPatchTimes::RESULT);
// FloatVec4 expected = FloatVec4{1, 4, 9, 16};
// XCTAssertEqual(expected, outputValue);
// }

@end

#pragma mark - Not

class MathPatchNot : public MathPatchUnary<not_op> {
 public:
  MathPatchNot() : MathPatchUnary(Builtin::NOT, "not") {}
};

@interface NotTest : BuiltinTest
@end

@implementation NotTest

- (Builtin)builtin {
  return Builtin::NOT;
}

- (std::unique_ptr<PatchPrototype>)patchPrototypeImpl {
  return std::make_unique<MathPatchNot>();
}

- (void)testNotOperatorFlipsValueWithBool {
  [self setInputValue:Bool(true) forPortAtIndex:0];
  [self evaluate];

  Bool outputValue = [self getOutputValueForPortTag:MathPatchNot::RESULT];
  Bool expected = false;
  XCTAssertEqual(expected, outputValue);
}

- (void)testNotOperatorFlipsValueWithIntegerNonZero {
  [self setInputValue:Integer(10) forPortAtIndex:0];
  [self evaluate];

  Bool outputValue = [self getOutputValueForPortTag:MathPatchNot::RESULT];
  Bool expected = Integer(0);
  XCTAssertEqual(expected, outputValue);
}

- (void)testNotOperatorFlipsValueWithIntegerZero {
  [self setInputValue:Integer(0) forPortAtIndex:0];
  [self evaluate];

  Bool outputValue = [self getOutputValueForPortTag:MathPatchNot::RESULT];
  Bool expected = Integer(1);
  XCTAssertEqual(expected, outputValue);
}

@end
