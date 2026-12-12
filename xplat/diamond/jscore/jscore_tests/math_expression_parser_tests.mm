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

#include <string>
#include <vector>

#include <TargetConditionals.h>

#import <XCTest/XCTest.h>

#include <diamond/jscore/math_expression_parser.h>

// MathExpressionParser is only used by the macOS Editor.
#if TARGET_OS_OSX

using namespace diamond::js;

@interface MathExpressionParserTests : XCTestCase

@end

@implementation MathExpressionParserTests

- (void)testSingleExpressionAnonymousOutput {
  MathExpressionParser parser("a+b");
  XCTAssertTrue(parser.isValid());

  const std::string expected =
      "outputValues[0][loopIndex] = inputValues[0]+inputValues[1]";
  const std::vector<std::string> expectedInputs = {"a", "b"};
  const std::vector<std::string> expectedOutputs = {""};

  XCTAssertEqual(
      expected,
      parser.parsedExpression(),
      "parsedExp: (%s)",
      parser.parsedExpression().c_str());
  XCTAssertEqual(expectedOutputs, parser.outputNames());
  XCTAssertEqual(expectedInputs, parser.inputNames());
}

- (void)testSingleExpressionNamedOutput {
  MathExpressionParser parser("c = a+b");
  XCTAssertTrue(parser.isValid());

  const std::string expected =
      "outputValues[0][loopIndex] = inputValues[0]+inputValues[1]";
  const std::vector<std::string> expectedInputs = {"a", "b"};
  const std::vector<std::string> expectedOutputs = {"c"};

  XCTAssertEqual(
      expected,
      parser.parsedExpression(),
      "parsedExp: (%s)",
      parser.parsedExpression().c_str());
  XCTAssertEqual(expectedOutputs, parser.outputNames());
  XCTAssertEqual(expectedInputs, parser.inputNames());
}

- (void)testComposedAssignment {
  MathExpressionParser parser(
      "k *= 4 + t"); // It's a bit weird but we currently allow this.
  XCTAssertTrue(parser.isValid());

  const std::string expected =
      "outputValues[0][loopIndex] *= 4 + inputValues[0]";
  const std::vector<std::string> expectedInputs = {"t"};
  const std::vector<std::string> expectedOutputs = {"k"};

  XCTAssertEqual(
      expected,
      parser.parsedExpression(),
      "parsedExp: (%s)",
      parser.parsedExpression().c_str());
  XCTAssertEqual(expectedOutputs, parser.outputNames());
  XCTAssertEqual(expectedInputs, parser.inputNames());
}

- (void)testSingleLiteralExpression {
  // This is not allowed, to just have a single constant even when is a valid JS
  // expression is not proper for MathExpression.
  MathExpressionParser parser("5");
  XCTAssertFalse(parser.isValid());
}

- (void)testSingleVariableNoOp {
  // This is not allowed, to just have a single constant even when is a valid JS
  // expression is not proper for MathExpression.
  MathExpressionParser parser("x");
  XCTAssertFalse(parser.isValid());
}

- (void)testSingleLiteralExpressionWithNamedOutput {
  // This is basically the same case as testSingleLiteralExpression but in this
  // case we allow this to pass currently maybe we should try to avoid this too.
  MathExpressionParser parser("c = 5");
  XCTAssertTrue(parser.isValid());

  const std::string expected = "outputValues[0][loopIndex] = 5";
  XCTAssertEqual(
      expected,
      parser.parsedExpression(),
      "parsedExp: (%s)",
      parser.parsedExpression().c_str());
}

- (void)testBadLValue {
  MathExpressionParser parser("a+b = c");
  XCTAssertFalse(parser.isValid());
}

- (void)testInputOutputNamedTheSame {
  // This is also weird, but we currently allow it as they refer to entirely
  // different variables.
  MathExpressionParser parser("a = a+b");
  XCTAssertTrue(parser.isValid());

  const std::string expected =
      "outputValues[0][loopIndex] = inputValues[0]+inputValues[1]";
  const std::vector<std::string> expectedInputs = {"a", "b"};
  const std::vector<std::string> expectedOutputs = {"a"};

  XCTAssertEqual(
      expected,
      parser.parsedExpression(),
      "parsedExp: (%s)",
      parser.parsedExpression().c_str());
  XCTAssertEqual(expectedOutputs, parser.outputNames());
  XCTAssertEqual(expectedInputs, parser.inputNames());
}

- (void)testDoubleAssignExpressionBothAnonymousOutputs {
  MathExpressionParser parser("a/b;b+a");
  XCTAssertTrue(parser.isValid());

  const std::string expected =
      "outputValues[0][loopIndex] = inputValues[0]/inputValues[1];outputValues[1][loopIndex] = inputValues[1]+inputValues[0]";
  const std::vector<std::string> expectedInputs = {"a", "b"};
  const std::vector<std::string> expectedOutputs = {"", ""};

  XCTAssertEqual(
      expected,
      parser.parsedExpression(),
      "parsedExp: (%s)",
      parser.parsedExpression().c_str());
  XCTAssertEqual(expectedOutputs, parser.outputNames());
  XCTAssertEqual(expectedInputs, parser.inputNames());
}

- (void)testDoubleAssignExpressionBothNamedOutputs {
  MathExpressionParser parser("c = a/b;d = b+a");
  XCTAssertTrue(parser.isValid());

  const std::string expected =
      "outputValues[0][loopIndex] = inputValues[0]/inputValues[1];outputValues[1][loopIndex] = inputValues[1]+inputValues[0]";
  const std::vector<std::string> expectedInputs = {"a", "b"};
  const std::vector<std::string> expectedOutputs = {"c", "d"};

  XCTAssertEqual(
      expected,
      parser.parsedExpression(),
      "parsedExp: (%s)",
      parser.parsedExpression().c_str());
  XCTAssertEqual(expectedOutputs, parser.outputNames());
  XCTAssertEqual(expectedInputs, parser.inputNames());
}

- (void)testDoubleAssignExpressionOnlyFirstNamedOutput {
  MathExpressionParser parser("c = a/b;b+a");
  XCTAssertTrue(parser.isValid());

  const std::string expected =
      "outputValues[0][loopIndex] = inputValues[0]/inputValues[1];outputValues[1][loopIndex] = inputValues[1]+inputValues[0]";
  const std::vector<std::string> expectedInputs = {"a", "b"};
  const std::vector<std::string> expectedOutputs = {"c", ""};

  XCTAssertEqual(
      expected,
      parser.parsedExpression(),
      "parsedExp: (%s)",
      parser.parsedExpression().c_str());
  XCTAssertEqual(expectedOutputs, parser.outputNames());
  XCTAssertEqual(expectedInputs, parser.inputNames());
}

- (void)testDoubleAssignExpressionOnlySecondNamedOutput {
  MathExpressionParser parser("a/b;d = b+a");
  XCTAssertTrue(parser.isValid());

  const std::string expected =
      "outputValues[0][loopIndex] = inputValues[0]/inputValues[1];outputValues[1][loopIndex] = inputValues[1]+inputValues[0]";
  const std::vector<std::string> expectedInputs = {"a", "b"};
  const std::vector<std::string> expectedOutputs = {"", "d"};

  XCTAssertEqual(
      expected,
      parser.parsedExpression(),
      "parsedExp: (%s)",
      parser.parsedExpression().c_str());
  XCTAssertEqual(expectedOutputs, parser.outputNames());
  XCTAssertEqual(expectedInputs, parser.inputNames());
}

- (void)testMathFunctionsWithInputArguments {
  MathExpressionParser parser("a / b * Math.sin(b) + 7.3");
  XCTAssertTrue(parser.isValid());

  const std::string expected =
      "outputValues[0][loopIndex] = inputValues[0] / inputValues[1] * Math.sin(inputValues[1]) + 7.3";
  const std::vector<std::string> expectedInputs = {"a", "b"};
  const std::vector<std::string> expectedOutputs = {""};

  XCTAssertEqual(
      expected,
      parser.parsedExpression(),
      "parsedExp: (%s)",
      parser.parsedExpression().c_str());
  XCTAssertEqual(expectedOutputs, parser.outputNames());
  XCTAssertEqual(expectedInputs, parser.inputNames());
}

- (void)testFunctionsWithoutInputArguments {
  // This parser validates semantically the expression but it is not a compiler,
  // so it doesn't know if the method factorial is defined or not
  MathExpressionParser parser("factorial(2)");
  XCTAssertTrue(parser.isValid());

  const std::string expected = "outputValues[0][loopIndex] = factorial(2)";
  const std::vector<std::string> expectedInputs = {};
  const std::vector<std::string> expectedOutputs = {""};

  XCTAssertEqual(
      expected,
      parser.parsedExpression(),
      "parsedExp: (%s)",
      parser.parsedExpression().c_str());
  XCTAssertEqual(expectedOutputs, parser.outputNames());
  XCTAssertEqual(expectedInputs, parser.inputNames());
}

- (void)testMathConstant {
  MathExpressionParser parser("2 * Math.PI * radius");
  XCTAssertTrue(parser.isValid());

  const std::string expected =
      "outputValues[0][loopIndex] = 2 * Math.PI * inputValues[0]";
  const std::vector<std::string> expectedInputs = {"radius"};
  const std::vector<std::string> expectedOutputs = {""};

  XCTAssertEqual(
      expected,
      parser.parsedExpression(),
      "parsedExp: (%s)",
      parser.parsedExpression().c_str());
  XCTAssertEqual(expectedOutputs, parser.outputNames());
  XCTAssertEqual(expectedInputs, parser.inputNames());
}

- (void)testLogicOperators {
  MathExpressionParser parser("a >=b");
  XCTAssertTrue(parser.isValid());

  const std::string expected =
      "outputValues[0][loopIndex] = inputValues[0] >=inputValues[1]";
  const std::vector<std::string> expectedInputs = {"a", "b"};
  const std::vector<std::string> expectedOutputs = {""};

  XCTAssertEqual(
      expected,
      parser.parsedExpression(),
      "parsedExp: (%s)",
      parser.parsedExpression().c_str());
  XCTAssertEqual(expectedOutputs, parser.outputNames());
  XCTAssertEqual(expectedInputs, parser.inputNames());
}

- (void)testDeclaringVariables {
  MathExpressionParser parser("let x = 4*f");
  XCTAssertFalse(parser.isValid());
}

- (void)testWhileLoop {
  MathExpressionParser parser("while(true)");
  XCTAssertFalse(parser.isValid());
}

- (void)testIfStatement {
  MathExpressionParser parser("if (a>b) 5");
  XCTAssertFalse(parser.isValid());
}

- (void)testSpreadOperator {
  MathExpressionParser parser("Math.sin(...[a, b, c])");
  XCTAssertTrue(parser.isValid());

  const std::string expected =
      "outputValues[0][loopIndex] = Math.sin(...[inputValues[0], inputValues[1], inputValues[2]])";
  const std::vector<std::string> expectedInputs = {"a", "b", "c"};
  const std::vector<std::string> expectedOutputs = {""};

  XCTAssertEqual(
      expected,
      parser.parsedExpression(),
      "parsedExp: (%s)",
      parser.parsedExpression().c_str());
  XCTAssertEqual(expectedOutputs, parser.outputNames());
  XCTAssertEqual(expectedInputs, parser.inputNames());
}

- (void)testUpdateExpression {
  MathExpressionParser parser("x++");
  XCTAssertTrue(parser.isValid());

  const std::string expected = "outputValues[0][loopIndex] = inputValues[0]++";
  const std::vector<std::string> expectedInputs = {
      "x",
  };
  const std::vector<std::string> expectedOutputs = {""};

  XCTAssertEqual(
      expected,
      parser.parsedExpression(),
      "parsedExp: (%s)",
      parser.parsedExpression().c_str());
  XCTAssertEqual(expectedOutputs, parser.outputNames());
  XCTAssertEqual(expectedInputs, parser.inputNames());
}

- (void)testUnaryExpression {
  MathExpressionParser parser("!a");
  XCTAssertTrue(parser.isValid());

  const std::string expected = "outputValues[0][loopIndex] = !inputValues[0]";
  const std::vector<std::string> expectedInputs = {
      "a",
  };
  const std::vector<std::string> expectedOutputs = {""};

  XCTAssertEqual(
      expected,
      parser.parsedExpression(),
      "parsedExp: (%s)",
      parser.parsedExpression().c_str());
  XCTAssertEqual(expectedOutputs, parser.outputNames());
  XCTAssertEqual(expectedInputs, parser.inputNames());
}

@end

#endif
