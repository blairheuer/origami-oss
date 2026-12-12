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

#pragma mark - Compare Patch

@interface ComparePatchTest : BuiltinTest
- (void)changeInputCountTo:(size_t)desiredInputCount;
@end

@implementation ComparePatchTest

/// Hacky implementation to change variable input count.
- (void)changeInputCountTo:(size_t)desiredInputCount {
  Patch patch = self.getPatch;
  auto oldInputs = patch.inputs;
  const size_t oldInputCount = oldInputs.size();
  if (oldInputCount == 0) {
    XCTFail(@"Patch has no inputs, so cannot change input count!");
    return;
  } else if (oldInputCount == desiredInputCount) {
    // Already the right number!
    return;
  }

  // Make a new vector with the number of desired copies of an old input.
  const auto& oldInput = oldInputs[0];
  std::vector<Port> newInputs;
  newInputs.reserve(desiredInputCount);
  for (size_t idx = 0; idx < desiredInputCount; ++idx) {
    newInputs.push_back(oldInput);
  }
  patch.inputs = newInputs;

  [self setPatch:std::move(patch)];
}

@end

#pragma mark - Equals Exactly

@interface EqualsExactlyTest : ComparePatchTest
@end

@implementation EqualsExactlyTest

- (Builtin)builtin {
  return Builtin::COMPARE_EQ;
}

- (std::unique_ptr<PatchPrototype>)patchPrototypeImpl {
  return std::make_unique<ComparePatch<eq_op>>(
      Builtin::COMPARE_EQ, "Equals Exactly");
}

- (void)testTwoInputs {
  // Descending
  [self setInputValue:Value(3.) forPortAtIndex:0];
  [self setInputValue:Value(2.) forPortAtIndex:1];
  [self evaluate];
  XCTAssertFalse(
      [self getOutputValueForPortTag:ComparePatch<eq_op>::Ports::RESULT]);

  // Ascending
  [self setInputValue:Value(1.) forPortAtIndex:0];
  [self setInputValue:Value(2.) forPortAtIndex:1];
  [self evaluate];
  XCTAssertFalse(
      [self getOutputValueForPortTag:ComparePatch<eq_op>::Ports::RESULT]);

  // Same
  [self setInputValue:Value(3.) forPortAtIndex:0];
  [self setInputValue:Value(3.) forPortAtIndex:1];
  [self evaluate];
  XCTAssertTrue(
      [self getOutputValueForPortTag:ComparePatch<eq_op>::Ports::RESULT]);
}

- (void)testThreeInputs {
  [self changeInputCountTo:3];

  // Descending
  [self setInputValue:Value(3.) forPortAtIndex:0];
  [self setInputValue:Value(2.) forPortAtIndex:1];
  [self setInputValue:Value(1.) forPortAtIndex:2];
  [self evaluate];
  XCTAssertFalse(
      [self getOutputValueForPortTag:ComparePatch<eq_op>::Ports::RESULT]);

  // Ascending
  [self setInputValue:Value(1.) forPortAtIndex:0];
  [self setInputValue:Value(2.) forPortAtIndex:1];
  [self setInputValue:Value(3.) forPortAtIndex:2];
  [self evaluate];
  XCTAssertFalse(
      [self getOutputValueForPortTag:ComparePatch<eq_op>::Ports::RESULT]);

  // Same
  [self setInputValue:Value(3.) forPortAtIndex:0];
  [self setInputValue:Value(3.) forPortAtIndex:1];
  [self setInputValue:Value(3.) forPortAtIndex:2];
  [self evaluate];
  XCTAssertTrue(
      [self getOutputValueForPortTag:ComparePatch<eq_op>::Ports::RESULT]);

  // Descending then Ascending
  [self setInputValue:Value(3.) forPortAtIndex:0];
  [self setInputValue:Value(2.) forPortAtIndex:1];
  [self setInputValue:Value(4.) forPortAtIndex:2];
  [self evaluate];
  XCTAssertFalse(
      [self getOutputValueForPortTag:ComparePatch<eq_op>::Ports::RESULT]);

  // Ascending then Descending
  [self setInputValue:Value(3.) forPortAtIndex:0];
  [self setInputValue:Value(4.) forPortAtIndex:1];
  [self setInputValue:Value(2.) forPortAtIndex:2];
  [self evaluate];
  XCTAssertFalse(
      [self getOutputValueForPortTag:ComparePatch<eq_op>::Ports::RESULT]);
}

- (void)testFiveInputs {
  [self changeInputCountTo:5];

  // Descending
  [self setInputValue:Value(5.) forPortAtIndex:0];
  [self setInputValue:Value(4.) forPortAtIndex:1];
  [self setInputValue:Value(3.) forPortAtIndex:2];
  [self setInputValue:Value(2.) forPortAtIndex:3];
  [self setInputValue:Value(1.) forPortAtIndex:4];
  [self evaluate];
  XCTAssertFalse(
      [self getOutputValueForPortTag:ComparePatch<eq_op>::Ports::RESULT]);

  // Ascending
  [self setInputValue:Value(1.) forPortAtIndex:0];
  [self setInputValue:Value(2.) forPortAtIndex:1];
  [self setInputValue:Value(3.) forPortAtIndex:2];
  [self setInputValue:Value(4.) forPortAtIndex:3];
  [self setInputValue:Value(5.) forPortAtIndex:4];
  [self evaluate];
  XCTAssertFalse(
      [self getOutputValueForPortTag:ComparePatch<eq_op>::Ports::RESULT]);

  // Same
  [self setInputValue:Value(3.) forPortAtIndex:0];
  [self setInputValue:Value(3.) forPortAtIndex:1];
  [self setInputValue:Value(3.) forPortAtIndex:2];
  [self setInputValue:Value(3.) forPortAtIndex:3];
  [self setInputValue:Value(3.) forPortAtIndex:4];
  [self evaluate];
  XCTAssertTrue(
      [self getOutputValueForPortTag:ComparePatch<eq_op>::Ports::RESULT]);

  // Descending then Ascending
  [self setInputValue:Value(3.) forPortAtIndex:0];
  [self setInputValue:Value(2.) forPortAtIndex:1];
  [self setInputValue:Value(1.) forPortAtIndex:2];
  [self setInputValue:Value(4.) forPortAtIndex:3];
  [self setInputValue:Value(5.) forPortAtIndex:4];
  [self evaluate];
  XCTAssertFalse(
      [self getOutputValueForPortTag:ComparePatch<eq_op>::Ports::RESULT]);

  // Ascending then Descending
  [self setInputValue:Value(3.) forPortAtIndex:0];
  [self setInputValue:Value(4.) forPortAtIndex:1];
  [self setInputValue:Value(5.) forPortAtIndex:2];
  [self setInputValue:Value(2.) forPortAtIndex:3];
  [self setInputValue:Value(1.) forPortAtIndex:4];
  [self evaluate];
  XCTAssertFalse(
      [self getOutputValueForPortTag:ComparePatch<eq_op>::Ports::RESULT]);
}

@end

#pragma mark - Greater Than

@interface GreaterThanTest : ComparePatchTest
@end

@implementation GreaterThanTest

- (Builtin)builtin {
  return Builtin::COMPARE_GT;
}

- (std::unique_ptr<PatchPrototype>)patchPrototypeImpl {
  return std::make_unique<ComparePatch<gt_op>>(
      Builtin::COMPARE_GT, "Greater Than");
}

- (void)testTwoInputs {
  // Descending
  [self setInputValue:Value(3.) forPortAtIndex:0];
  [self setInputValue:Value(2.) forPortAtIndex:1];
  [self evaluate];
  XCTAssertTrue(
      [self getOutputValueForPortTag:ComparePatch<gt_op>::Ports::RESULT]);

  // Ascending
  [self setInputValue:Value(1.) forPortAtIndex:0];
  [self setInputValue:Value(2.) forPortAtIndex:1];
  [self evaluate];
  XCTAssertFalse(
      [self getOutputValueForPortTag:ComparePatch<gt_op>::Ports::RESULT]);

  // Same
  [self setInputValue:Value(3.) forPortAtIndex:0];
  [self setInputValue:Value(3.) forPortAtIndex:1];
  [self evaluate];
  XCTAssertFalse(
      [self getOutputValueForPortTag:ComparePatch<gt_op>::Ports::RESULT]);
}

- (void)testThreeInputs {
  [self changeInputCountTo:3];

  // Descending
  [self setInputValue:Value(3.) forPortAtIndex:0];
  [self setInputValue:Value(2.) forPortAtIndex:1];
  [self setInputValue:Value(1.) forPortAtIndex:2];
  [self evaluate];
  XCTAssertTrue(
      [self getOutputValueForPortTag:ComparePatch<gt_op>::Ports::RESULT]);

  // Ascending
  [self setInputValue:Value(1.) forPortAtIndex:0];
  [self setInputValue:Value(2.) forPortAtIndex:1];
  [self setInputValue:Value(3.) forPortAtIndex:2];
  [self evaluate];
  XCTAssertFalse(
      [self getOutputValueForPortTag:ComparePatch<gt_op>::Ports::RESULT]);

  // Same
  [self setInputValue:Value(3.) forPortAtIndex:0];
  [self setInputValue:Value(3.) forPortAtIndex:1];
  [self setInputValue:Value(3.) forPortAtIndex:2];
  [self evaluate];
  XCTAssertFalse(
      [self getOutputValueForPortTag:ComparePatch<gt_op>::Ports::RESULT]);

  // Descending then Ascending
  [self setInputValue:Value(3.) forPortAtIndex:0];
  [self setInputValue:Value(2.) forPortAtIndex:1];
  [self setInputValue:Value(4.) forPortAtIndex:2];
  [self evaluate];
  XCTAssertFalse(
      [self getOutputValueForPortTag:ComparePatch<gt_op>::Ports::RESULT]);

  // Ascending then Descending
  [self setInputValue:Value(3.) forPortAtIndex:0];
  [self setInputValue:Value(4.) forPortAtIndex:1];
  [self setInputValue:Value(2.) forPortAtIndex:2];
  [self evaluate];
  XCTAssertFalse(
      [self getOutputValueForPortTag:ComparePatch<lt_op>::Ports::RESULT]);
}

- (void)testFiveInputs {
  [self changeInputCountTo:5];

  // Descending
  [self setInputValue:Value(5.) forPortAtIndex:0];
  [self setInputValue:Value(4.) forPortAtIndex:1];
  [self setInputValue:Value(3.) forPortAtIndex:2];
  [self setInputValue:Value(2.) forPortAtIndex:3];
  [self setInputValue:Value(1.) forPortAtIndex:4];
  [self evaluate];
  XCTAssertTrue(
      [self getOutputValueForPortTag:ComparePatch<gt_op>::Ports::RESULT]);

  // Ascending
  [self setInputValue:Value(1.) forPortAtIndex:0];
  [self setInputValue:Value(2.) forPortAtIndex:1];
  [self setInputValue:Value(3.) forPortAtIndex:2];
  [self setInputValue:Value(4.) forPortAtIndex:3];
  [self setInputValue:Value(5.) forPortAtIndex:4];
  [self evaluate];
  XCTAssertFalse(
      [self getOutputValueForPortTag:ComparePatch<gt_op>::Ports::RESULT]);

  // Same
  [self setInputValue:Value(3.) forPortAtIndex:0];
  [self setInputValue:Value(3.) forPortAtIndex:1];
  [self setInputValue:Value(3.) forPortAtIndex:2];
  [self setInputValue:Value(3.) forPortAtIndex:3];
  [self setInputValue:Value(3.) forPortAtIndex:4];
  [self evaluate];
  XCTAssertFalse(
      [self getOutputValueForPortTag:ComparePatch<gt_op>::Ports::RESULT]);

  // Descending then Ascending
  [self setInputValue:Value(3.) forPortAtIndex:0];
  [self setInputValue:Value(2.) forPortAtIndex:1];
  [self setInputValue:Value(1.) forPortAtIndex:2];
  [self setInputValue:Value(4.) forPortAtIndex:3];
  [self setInputValue:Value(5.) forPortAtIndex:4];
  [self evaluate];
  XCTAssertFalse(
      [self getOutputValueForPortTag:ComparePatch<gt_op>::Ports::RESULT]);

  // Ascending then Descending
  [self setInputValue:Value(3.) forPortAtIndex:0];
  [self setInputValue:Value(4.) forPortAtIndex:1];
  [self setInputValue:Value(5.) forPortAtIndex:2];
  [self setInputValue:Value(2.) forPortAtIndex:3];
  [self setInputValue:Value(1.) forPortAtIndex:4];
  [self evaluate];
  XCTAssertFalse(
      [self getOutputValueForPortTag:ComparePatch<gt_op>::Ports::RESULT]);
}

@end

#pragma mark - Greater Than or Equal

@interface GreaterThanOrEqualTest : ComparePatchTest
@end

@implementation GreaterThanOrEqualTest

- (Builtin)builtin {
  return Builtin::COMPARE_GTEQ;
}

- (std::unique_ptr<PatchPrototype>)patchPrototypeImpl {
  return std::make_unique<ComparePatch<gteq_op>>(
      Builtin::COMPARE_GTEQ, "Greater Than or Equal");
}

- (void)testTwoInputs {
  // Descending
  [self setInputValue:Value(3.) forPortAtIndex:0];
  [self setInputValue:Value(2.) forPortAtIndex:1];
  [self evaluate];
  XCTAssertTrue(
      [self getOutputValueForPortTag:ComparePatch<gteq_op>::Ports::RESULT]);

  // Ascending
  [self setInputValue:Value(1.) forPortAtIndex:0];
  [self setInputValue:Value(2.) forPortAtIndex:1];
  [self evaluate];
  XCTAssertFalse(
      [self getOutputValueForPortTag:ComparePatch<gteq_op>::Ports::RESULT]);

  // Same
  [self setInputValue:Value(3.) forPortAtIndex:0];
  [self setInputValue:Value(3.) forPortAtIndex:1];
  [self evaluate];
  XCTAssertTrue(
      [self getOutputValueForPortTag:ComparePatch<gteq_op>::Ports::RESULT]);
}

- (void)testThreeInputs {
  [self changeInputCountTo:3];

  // Descending
  [self setInputValue:Value(3.) forPortAtIndex:0];
  [self setInputValue:Value(2.) forPortAtIndex:1];
  [self setInputValue:Value(1.) forPortAtIndex:2];
  [self evaluate];
  XCTAssertTrue(
      [self getOutputValueForPortTag:ComparePatch<gteq_op>::Ports::RESULT]);

  // Ascending
  [self setInputValue:Value(1.) forPortAtIndex:0];
  [self setInputValue:Value(2.) forPortAtIndex:1];
  [self setInputValue:Value(3.) forPortAtIndex:2];
  [self evaluate];
  XCTAssertFalse(
      [self getOutputValueForPortTag:ComparePatch<gteq_op>::Ports::RESULT]);

  // Same
  [self setInputValue:Value(3.) forPortAtIndex:0];
  [self setInputValue:Value(3.) forPortAtIndex:1];
  [self setInputValue:Value(3.) forPortAtIndex:2];
  [self evaluate];
  XCTAssertTrue(
      [self getOutputValueForPortTag:ComparePatch<gteq_op>::Ports::RESULT]);

  // Descending then Ascending
  [self setInputValue:Value(3.) forPortAtIndex:0];
  [self setInputValue:Value(2.) forPortAtIndex:1];
  [self setInputValue:Value(4.) forPortAtIndex:2];
  [self evaluate];
  XCTAssertFalse(
      [self getOutputValueForPortTag:ComparePatch<gteq_op>::Ports::RESULT]);

  // Ascending then Descending
  [self setInputValue:Value(3.) forPortAtIndex:0];
  [self setInputValue:Value(4.) forPortAtIndex:1];
  [self setInputValue:Value(2.) forPortAtIndex:2];
  [self evaluate];
  XCTAssertFalse(
      [self getOutputValueForPortTag:ComparePatch<gteq_op>::Ports::RESULT]);
}

- (void)testFiveInputs {
  [self changeInputCountTo:5];

  // Descending
  [self setInputValue:Value(5.) forPortAtIndex:0];
  [self setInputValue:Value(4.) forPortAtIndex:1];
  [self setInputValue:Value(3.) forPortAtIndex:2];
  [self setInputValue:Value(2.) forPortAtIndex:3];
  [self setInputValue:Value(1.) forPortAtIndex:4];
  [self evaluate];
  XCTAssertTrue(
      [self getOutputValueForPortTag:ComparePatch<gteq_op>::Ports::RESULT]);

  // Ascending
  [self setInputValue:Value(1.) forPortAtIndex:0];
  [self setInputValue:Value(2.) forPortAtIndex:1];
  [self setInputValue:Value(3.) forPortAtIndex:2];
  [self setInputValue:Value(4.) forPortAtIndex:3];
  [self setInputValue:Value(5.) forPortAtIndex:4];
  [self evaluate];
  XCTAssertFalse(
      [self getOutputValueForPortTag:ComparePatch<gteq_op>::Ports::RESULT]);

  // Same
  [self setInputValue:Value(3.) forPortAtIndex:0];
  [self setInputValue:Value(3.) forPortAtIndex:1];
  [self setInputValue:Value(3.) forPortAtIndex:2];
  [self setInputValue:Value(3.) forPortAtIndex:3];
  [self setInputValue:Value(3.) forPortAtIndex:4];
  [self evaluate];
  XCTAssertTrue(
      [self getOutputValueForPortTag:ComparePatch<gteq_op>::Ports::RESULT]);

  // Descending then Ascending
  [self setInputValue:Value(3.) forPortAtIndex:0];
  [self setInputValue:Value(2.) forPortAtIndex:1];
  [self setInputValue:Value(1.) forPortAtIndex:2];
  [self setInputValue:Value(4.) forPortAtIndex:3];
  [self setInputValue:Value(5.) forPortAtIndex:4];
  [self evaluate];
  XCTAssertFalse(
      [self getOutputValueForPortTag:ComparePatch<gteq_op>::Ports::RESULT]);

  // Ascending then Descending
  [self setInputValue:Value(3.) forPortAtIndex:0];
  [self setInputValue:Value(4.) forPortAtIndex:1];
  [self setInputValue:Value(5.) forPortAtIndex:2];
  [self setInputValue:Value(2.) forPortAtIndex:3];
  [self setInputValue:Value(1.) forPortAtIndex:4];
  [self evaluate];
  XCTAssertFalse(
      [self getOutputValueForPortTag:ComparePatch<gteq_op>::Ports::RESULT]);
}

@end

#pragma mark - Less Than

@interface LessThanTest : ComparePatchTest
@end

@implementation LessThanTest

- (Builtin)builtin {
  return Builtin::COMPARE_LT;
}

- (std::unique_ptr<PatchPrototype>)patchPrototypeImpl {
  return std::make_unique<ComparePatch<lt_op>>(
      Builtin::COMPARE_LT, "Less Than");
}

- (void)testTwoInputs {
  // Descending
  [self setInputValue:Value(3.) forPortAtIndex:0];
  [self setInputValue:Value(2.) forPortAtIndex:1];
  [self evaluate];
  XCTAssertFalse(
      [self getOutputValueForPortTag:ComparePatch<lt_op>::Ports::RESULT]);

  // Ascending
  [self setInputValue:Value(1.) forPortAtIndex:0];
  [self setInputValue:Value(2.) forPortAtIndex:1];
  [self evaluate];
  XCTAssertTrue(
      [self getOutputValueForPortTag:ComparePatch<lt_op>::Ports::RESULT]);

  // Same
  [self setInputValue:Value(3.) forPortAtIndex:0];
  [self setInputValue:Value(3.) forPortAtIndex:1];
  [self evaluate];
  XCTAssertFalse(
      [self getOutputValueForPortTag:ComparePatch<lt_op>::Ports::RESULT]);
}

- (void)testThreeInputs {
  [self changeInputCountTo:3];

  // Descending
  [self setInputValue:Value(3.) forPortAtIndex:0];
  [self setInputValue:Value(2.) forPortAtIndex:1];
  [self setInputValue:Value(1.) forPortAtIndex:2];
  [self evaluate];
  XCTAssertFalse(
      [self getOutputValueForPortTag:ComparePatch<lt_op>::Ports::RESULT]);

  // Ascending
  [self setInputValue:Value(1.) forPortAtIndex:0];
  [self setInputValue:Value(2.) forPortAtIndex:1];
  [self setInputValue:Value(3.) forPortAtIndex:2];
  [self evaluate];
  XCTAssertTrue(
      [self getOutputValueForPortTag:ComparePatch<lt_op>::Ports::RESULT]);

  // Same
  [self setInputValue:Value(3.) forPortAtIndex:0];
  [self setInputValue:Value(3.) forPortAtIndex:1];
  [self setInputValue:Value(3.) forPortAtIndex:2];
  [self evaluate];
  XCTAssertFalse(
      [self getOutputValueForPortTag:ComparePatch<lt_op>::Ports::RESULT]);

  // Descending then Ascending
  [self setInputValue:Value(3.) forPortAtIndex:0];
  [self setInputValue:Value(2.) forPortAtIndex:1];
  [self setInputValue:Value(4.) forPortAtIndex:2];
  [self evaluate];
  XCTAssertFalse(
      [self getOutputValueForPortTag:ComparePatch<lt_op>::Ports::RESULT]);

  // Ascending then Descending
  [self setInputValue:Value(3.) forPortAtIndex:0];
  [self setInputValue:Value(4.) forPortAtIndex:1];
  [self setInputValue:Value(2.) forPortAtIndex:2];
  [self evaluate];
  XCTAssertFalse(
      [self getOutputValueForPortTag:ComparePatch<lt_op>::Ports::RESULT]);
}

- (void)testFiveInputs {
  [self changeInputCountTo:5];

  // Descending
  [self setInputValue:Value(5.) forPortAtIndex:0];
  [self setInputValue:Value(4.) forPortAtIndex:1];
  [self setInputValue:Value(3.) forPortAtIndex:2];
  [self setInputValue:Value(2.) forPortAtIndex:3];
  [self setInputValue:Value(1.) forPortAtIndex:4];
  [self evaluate];
  XCTAssertFalse(
      [self getOutputValueForPortTag:ComparePatch<lt_op>::Ports::RESULT]);

  // Ascending
  [self setInputValue:Value(1.) forPortAtIndex:0];
  [self setInputValue:Value(2.) forPortAtIndex:1];
  [self setInputValue:Value(3.) forPortAtIndex:2];
  [self setInputValue:Value(4.) forPortAtIndex:3];
  [self setInputValue:Value(5.) forPortAtIndex:4];
  [self evaluate];
  XCTAssertTrue(
      [self getOutputValueForPortTag:ComparePatch<lt_op>::Ports::RESULT]);

  // Same
  [self setInputValue:Value(3.) forPortAtIndex:0];
  [self setInputValue:Value(3.) forPortAtIndex:1];
  [self setInputValue:Value(3.) forPortAtIndex:2];
  [self setInputValue:Value(3.) forPortAtIndex:3];
  [self setInputValue:Value(3.) forPortAtIndex:4];
  [self evaluate];
  XCTAssertFalse(
      [self getOutputValueForPortTag:ComparePatch<lt_op>::Ports::RESULT]);

  // Descending then Ascending
  [self setInputValue:Value(3.) forPortAtIndex:0];
  [self setInputValue:Value(2.) forPortAtIndex:1];
  [self setInputValue:Value(1.) forPortAtIndex:2];
  [self setInputValue:Value(4.) forPortAtIndex:3];
  [self setInputValue:Value(5.) forPortAtIndex:4];
  [self evaluate];
  XCTAssertFalse(
      [self getOutputValueForPortTag:ComparePatch<lt_op>::Ports::RESULT]);

  // Ascending then Descending
  [self setInputValue:Value(3.) forPortAtIndex:0];
  [self setInputValue:Value(4.) forPortAtIndex:1];
  [self setInputValue:Value(5.) forPortAtIndex:2];
  [self setInputValue:Value(2.) forPortAtIndex:3];
  [self setInputValue:Value(1.) forPortAtIndex:4];
  [self evaluate];
  XCTAssertFalse(
      [self getOutputValueForPortTag:ComparePatch<lt_op>::Ports::RESULT]);
}

@end

#pragma mark - Less Than or Equal

@interface LessThanOrEqualTest : ComparePatchTest
@end

@implementation LessThanOrEqualTest

- (Builtin)builtin {
  return Builtin::COMPARE_LTEQ;
}

- (std::unique_ptr<PatchPrototype>)patchPrototypeImpl {
  return std::make_unique<ComparePatch<lteq_op>>(
      Builtin::COMPARE_LTEQ, "Less Than or Equal");
}

- (void)testTwoInputs {
  // Descending
  [self setInputValue:Value(3.) forPortAtIndex:0];
  [self setInputValue:Value(2.) forPortAtIndex:1];
  [self evaluate];
  XCTAssertFalse(
      [self getOutputValueForPortTag:ComparePatch<lteq_op>::Ports::RESULT]);

  // Ascending
  [self setInputValue:Value(1.) forPortAtIndex:0];
  [self setInputValue:Value(2.) forPortAtIndex:1];
  [self evaluate];
  XCTAssertTrue(
      [self getOutputValueForPortTag:ComparePatch<lteq_op>::Ports::RESULT]);

  // Same
  [self setInputValue:Value(3.) forPortAtIndex:0];
  [self setInputValue:Value(3.) forPortAtIndex:1];
  [self evaluate];
  XCTAssertTrue(
      [self getOutputValueForPortTag:ComparePatch<lteq_op>::Ports::RESULT]);
}

- (void)testThreeInputs {
  [self changeInputCountTo:3];

  // Descending
  [self setInputValue:Value(3.) forPortAtIndex:0];
  [self setInputValue:Value(2.) forPortAtIndex:1];
  [self setInputValue:Value(1.) forPortAtIndex:2];
  [self evaluate];
  XCTAssertFalse(
      [self getOutputValueForPortTag:ComparePatch<lteq_op>::Ports::RESULT]);

  // Ascending
  [self setInputValue:Value(1.) forPortAtIndex:0];
  [self setInputValue:Value(2.) forPortAtIndex:1];
  [self setInputValue:Value(3.) forPortAtIndex:2];
  [self evaluate];
  XCTAssertTrue(
      [self getOutputValueForPortTag:ComparePatch<lteq_op>::Ports::RESULT]);

  // Same
  [self setInputValue:Value(3.) forPortAtIndex:0];
  [self setInputValue:Value(3.) forPortAtIndex:1];
  [self setInputValue:Value(3.) forPortAtIndex:2];
  [self evaluate];
  XCTAssertTrue(
      [self getOutputValueForPortTag:ComparePatch<lteq_op>::Ports::RESULT]);

  // Descending then Ascending
  [self setInputValue:Value(3.) forPortAtIndex:0];
  [self setInputValue:Value(2.) forPortAtIndex:1];
  [self setInputValue:Value(4.) forPortAtIndex:2];
  [self evaluate];
  XCTAssertFalse(
      [self getOutputValueForPortTag:ComparePatch<lteq_op>::Ports::RESULT]);

  // Ascending then Descending
  [self setInputValue:Value(3.) forPortAtIndex:0];
  [self setInputValue:Value(4.) forPortAtIndex:1];
  [self setInputValue:Value(2.) forPortAtIndex:2];
  [self evaluate];
  XCTAssertFalse(
      [self getOutputValueForPortTag:ComparePatch<lteq_op>::Ports::RESULT]);
}

- (void)testFiveInputs {
  [self changeInputCountTo:5];

  // Descending
  [self setInputValue:Value(5.) forPortAtIndex:0];
  [self setInputValue:Value(4.) forPortAtIndex:1];
  [self setInputValue:Value(3.) forPortAtIndex:2];
  [self setInputValue:Value(2.) forPortAtIndex:3];
  [self setInputValue:Value(1.) forPortAtIndex:4];
  [self evaluate];
  XCTAssertFalse(
      [self getOutputValueForPortTag:ComparePatch<lteq_op>::Ports::RESULT]);

  // Ascending
  [self setInputValue:Value(1.) forPortAtIndex:0];
  [self setInputValue:Value(2.) forPortAtIndex:1];
  [self setInputValue:Value(3.) forPortAtIndex:2];
  [self setInputValue:Value(4.) forPortAtIndex:3];
  [self setInputValue:Value(5.) forPortAtIndex:4];
  [self evaluate];
  XCTAssertTrue(
      [self getOutputValueForPortTag:ComparePatch<lteq_op>::Ports::RESULT]);

  // Same
  [self setInputValue:Value(3.) forPortAtIndex:0];
  [self setInputValue:Value(3.) forPortAtIndex:1];
  [self setInputValue:Value(3.) forPortAtIndex:2];
  [self setInputValue:Value(3.) forPortAtIndex:3];
  [self setInputValue:Value(3.) forPortAtIndex:4];
  [self evaluate];
  XCTAssertTrue(
      [self getOutputValueForPortTag:ComparePatch<lteq_op>::Ports::RESULT]);

  // Descending then Ascending
  [self setInputValue:Value(3.) forPortAtIndex:0];
  [self setInputValue:Value(2.) forPortAtIndex:1];
  [self setInputValue:Value(1.) forPortAtIndex:2];
  [self setInputValue:Value(4.) forPortAtIndex:3];
  [self setInputValue:Value(5.) forPortAtIndex:4];
  [self evaluate];
  XCTAssertFalse(
      [self getOutputValueForPortTag:ComparePatch<lteq_op>::Ports::RESULT]);

  // Ascending then Descending
  [self setInputValue:Value(3.) forPortAtIndex:0];
  [self setInputValue:Value(4.) forPortAtIndex:1];
  [self setInputValue:Value(5.) forPortAtIndex:2];
  [self setInputValue:Value(2.) forPortAtIndex:3];
  [self setInputValue:Value(1.) forPortAtIndex:4];
  [self evaluate];
  XCTAssertFalse(
      [self getOutputValueForPortTag:ComparePatch<lteq_op>::Ports::RESULT]);
}

@end
