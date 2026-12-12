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

#import <EditorTestInfra/DETestEditor.h>
#import <EditorTestInfra/DTComposition.h>
#import <Model/DEConnectionModel.h>

using namespace diamond::engine;

@interface EvaluatorTests : XCTestCase
@end

@implementation EvaluatorTests

- (void)testBackwardsEdgeCounter
{
  const ID mathPatchID = 1001;
  const ID splitterID = 1002;

  // Backwards connection from splitter back into plus patch to add one to total every frame.
  DTComposition c = DTComposition()
                      .child(DTSplitter(Type::FLOAT, "Backwards", splitterID).input((Float)0.))
                      .child(DTBuiltinPatch(Type::FLOAT, "+", "builtin.math.add", mathPatchID)
                               .inputByIndex(0, (Float)0.)
                               .inputByIndex(1, (Float)1.))
                      .connect({// splitter output to first input on math patch
                                .from = {.patch = splitterID, .tag = DESplitterPortTagResult},
                                .to = {.patch = mathPatchID, .index = 0}})
                      .connect({// math patch output to splitter input
                                .from = {.patch = mathPatchID, .index = 0},
                                .to = {.patch = splitterID, .tag = DESplitterPortTagInput}});

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c
                                                            settings:{.stepFirstFrame = NO}
                                                                test:self
                                                               error:&error];
  XCTAssertNil(error, @"error %@", error.description);

  // Check that value goes 0, 1, 2, 3...
  const auto splitterPatch =
    [testEditor.modelController.composition.root.patchGraph findPatchWithIdentifier:splitterID];
  const auto splitterOutput = splitterPatch.outputs.firstObject;

  DEValue * (^currentSplitterOutputValue)(void) = ^(void) {
    return testEditor.modelController.portValues[@(splitterOutput.identifier)] ?: splitterOutput.defaultValue;
  };

  XCTAssertEqualObjects(
    currentSplitterOutputValue(), [DEValue valueWithFloat:0.], @"Splitter output should have value of 0 initially.");

  [testEditor evaluateAndWaitEditorUpdate:self];
  XCTAssertEqualObjects(currentSplitterOutputValue(),
                        [DEValue valueWithFloat:1.],
                        @"Splitter output should have value of 1 after next frame.");

  [testEditor evaluateAndWaitEditorUpdate:self];
  XCTAssertEqualObjects(currentSplitterOutputValue(),
                        [DEValue valueWithFloat:2.],
                        @"Splitter output should have value of 2 after next frame.");

  [testEditor evaluateAndWaitEditorUpdate:self];
  XCTAssertEqualObjects(currentSplitterOutputValue(),
                        [DEValue valueWithFloat:3.],
                        @"Splitter output should have value of 3 after next frame.");

  // Confirm the backwards edge is what we expect (tested after values, since
  // backwards edges come back with the values on evaluate).
  NSArray<DEConnectionModel *> *backwardsEdges = testEditor.modelController.backwardsEdges;
  XCTAssertEqual(backwardsEdges.count, 1, @"Should have one and only one backwards edge.");
  DEConnectionModel *backwardsEdge = backwardsEdges.firstObject;
  XCTAssertEqual(backwardsEdge.fromPatch, splitterID);
  XCTAssertEqual(backwardsEdge.fromPort, splitterOutput.identifier);
}

- (void)testBackwardsEdgeFlipper
{
  const ID notPatchID = 1001;
  const ID splitterID = 1002;

  // Backwards connection from splitter back into not patch to flip on each frame.
  DTComposition c = DTComposition()
                      .child(DTSplitter(Type::BOOLEAN, "Backwards", splitterID).input((Bool) false))
                      .child(DTBuiltinPatch(Type::BOOLEAN, "Not", "builtin.logic.not", notPatchID))
                      .connect({// splitter output to input on not patch
                                .from = {.patch = notPatchID, .index = 0},
                                .to = {.patch = splitterID, .tag = DESplitterPortTagInput}})
                      .connect({// not patch output to splitter input
                                .from = {.patch = splitterID, .tag = DESplitterPortTagResult},
                                .to = {.patch = notPatchID, .index = 0}});

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c
                                                            settings:{.stepFirstFrame = NO}
                                                                test:self
                                                               error:&error];
  XCTAssertNil(error, @"error %@", error.description);

  // Check that value goes false, true, false, true...
  const auto splitterPatch =
    [testEditor.modelController.composition.root.patchGraph findPatchWithIdentifier:splitterID];
  const auto splitterOutput = splitterPatch.outputs.firstObject;

  DEValue * (^currentSplitterOutputValue)(void) = ^(void) {
    return testEditor.modelController.portValues[@(splitterOutput.identifier)] ?: splitterOutput.defaultValue;
  };

  XCTAssertEqualObjects(
    currentSplitterOutputValue(), [DEValue valueWithBool:NO], @"Splitter output should be NO initially.");

  [testEditor evaluateAndWaitEditorUpdate:self];
  XCTAssertEqualObjects(
    currentSplitterOutputValue(), [DEValue valueWithBool:YES], @"Splitter output should be YES after next frame.");

  [testEditor evaluateAndWaitEditorUpdate:self];
  XCTAssertEqualObjects(
    currentSplitterOutputValue(), [DEValue valueWithBool:NO], @"Splitter output should be NO after next frame.");

  [testEditor evaluateAndWaitEditorUpdate:self];
  XCTAssertEqualObjects(
    currentSplitterOutputValue(), [DEValue valueWithBool:YES], @"Splitter output should be YES after next frame.");

  [testEditor evaluateAndWaitEditorUpdate:self];
  XCTAssertEqualObjects(
    currentSplitterOutputValue(), [DEValue valueWithBool:NO], @"Splitter output should be NO after next frame.");

  // Confirm the backwards edge is what we expect (tested after values, since
  // backwards edges come back with the values on evaluate).
  NSArray<DEConnectionModel *> *backwardsEdges = testEditor.modelController.backwardsEdges;
  XCTAssertEqual(backwardsEdges.count, 1, @"Should have one and only one backwards edge.");
  DEConnectionModel *backwardsEdge = backwardsEdges.firstObject;
  XCTAssertEqual(backwardsEdge.fromPatch, splitterID);
  XCTAssertEqual(backwardsEdge.fromPort, splitterOutput.identifier);
}

- (void)testBackwardsEdgeOutOfMacro
{
  const DEIdentifier mainComponentID = 1001;
  const DEIdentifier mainInputPatchID = 1002;
  const DEIdentifier mainOutputPatchID = 1003;
  const DEIdentifier mainMathPatchID = 1004;
  const DEIdentifier instanceComponentID = 2001;
  const DEIdentifier splitterID = 3001;

  // A backwards connection coming out of a component that adds one to the input.
  DTComposition c =
    DTComposition()
      .mainComponent(DTMainComponent("Plus One", mainComponentID)
                       .input({.name = "Input", .tag = 101, .type = Type::FLOAT, .groupPatchID = mainInputPatchID})
                       .output({.name = "Output", .tag = 201, .type = Type::FLOAT, .groupPatchID = mainOutputPatchID})
                       .child(DTBuiltinPatch(Type::FLOAT, "+", "builtin.math.add", mainMathPatchID)
                                .inputByIndex(0, (Float)0.)
                                .inputByIndex(1, (Float)1.))
                       .connect({// connect component input to math patch
                                 .from = {.patch = mainInputPatchID, .tag = DESplitterPortTagResult},
                                 .to = {.patch = mainMathPatchID, .index = 0}})
                       .connect({// connect math patch output to component output
                                 .from = {.patch = mainMathPatchID, .index = 0},
                                 .to = {.patch = mainOutputPatchID, .tag = DESplitterPortTagInput}}))
      .child(DTPatchComponentInstance("Plus One", instanceComponentID))
      .child(DTSplitter(Type::FLOAT, "Splitter", splitterID).input((Float)0.))
      .connect({// splitter output to input on not patch
                .from = {.patch = instanceComponentID, .tag = 201},
                .to = {.patch = splitterID, .tag = DESplitterPortTagInput}})
      .connect({// not patch output to splitter input
                .from = {.patch = splitterID, .tag = DESplitterPortTagResult},
                .to = {.patch = instanceComponentID, .tag = 101}});

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c
                                                            settings:{.stepFirstFrame = NO}
                                                                test:self
                                                               error:&error];
  XCTAssertNil(error, @"error %@", error.description);

  // Check that value goes 0, 1, 2, 3...
  const auto patchInstance =
    [testEditor.modelController.composition.root.patchGraph findPatchWithIdentifier:instanceComponentID];
  const auto patchInstanceOutput = patchInstance.outputs.firstObject;

  DEValue * (^currentOutputValue)(void) = ^(void) {
    return testEditor.modelController.portValues[@(patchInstanceOutput.identifier)] ?: patchInstanceOutput.defaultValue;
  };

  XCTAssertEqualObjects(currentOutputValue(), [DEValue valueWithFloat:0.], @"Output should have value of 0 initially.");

  [testEditor evaluateAndWaitEditorUpdate:self];
  XCTAssertEqualObjects(
    currentOutputValue(), [DEValue valueWithFloat:1.], @"Output should have value of 1 after next frame.");

  [testEditor evaluateAndWaitEditorUpdate:self];
  XCTAssertEqualObjects(
    currentOutputValue(), [DEValue valueWithFloat:2.], @"Output should have value of 2 after next frame.");

  [testEditor evaluateAndWaitEditorUpdate:self];
  XCTAssertEqualObjects(
    currentOutputValue(), [DEValue valueWithFloat:3.], @"Output should have value of 3 after next frame.");

  // Confirm the backwards edge is what we expect (tested after values, since
  // backwards edges come back with the values on evaluate).
  NSArray<DEConnectionModel *> *backwardsEdges = testEditor.modelController.backwardsEdges;
  XCTAssertEqual(backwardsEdges.count, 1, @"Should have one and only one backwards edge.");
  DEConnectionModel *backwardsEdge = backwardsEdges.firstObject;
  XCTAssertEqual(backwardsEdge.fromPatch, patchInstance.identifier);
  XCTAssertEqual(backwardsEdge.fromPort, patchInstanceOutput.identifier);
}

@end
