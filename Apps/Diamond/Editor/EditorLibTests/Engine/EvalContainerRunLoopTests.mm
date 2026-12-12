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
#import <Engine/core/builtins.h>
#import <Engine/core/engine.h>
#import <Engine/evaluation/EvalCompositionStaticValueManager.h>
#import <Engine/evaluation/EvalContainer.h>
#import <Engine/evaluation/EvalContainerInstance.h>
#import <Engine/evaluation/EvalContainerRunLoop.h>
#import <Engine/evaluation/EvalLayerRootInstance.h>
#import <Engine/evaluation/EvalTreeBuilder.h>
#import <Engine/execution/ExecRoot.h>
#import <diamond/foundation/ExecPatch.h>

using namespace diamond::engine;

@interface EvalContainerRunLoopTests : XCTestCase
@end

@implementation EvalContainerRunLoopTests

- (void)test_evaluateInOrderAndReset
{
  const ID aSplitterID = 12345;
  const ID bSplitterID = 23456;
  const ID cSplitterID = 34567;
  const ID dSplitterID = 45678;
  const ID eSplitterID = 56789;
  FrameNumber currentFrame = 1;

  // Create composition with patches in root:
  //
  // Splitter A ───> Splitter B ───> Splitter C ───> Splitter D ───> Splitter E
  //
  DTComposition c = DTComposition()
                      .child(DTSplitter(Type::FLOAT, "Splitter A", aSplitterID))
                      .child(DTSplitter(Type::FLOAT, "Splitter B", bSplitterID))
                      .connect({.from = {.patch = aSplitterID, .tag = DESplitterPortTagResult},
                                .to = {.patch = bSplitterID, .tag = DESplitterPortTagInput}})
                      .child(DTSplitter(Type::FLOAT, "Splitter C", cSplitterID))
                      .connect({.from = {.patch = bSplitterID, .tag = DESplitterPortTagResult},
                                .to = {.patch = cSplitterID, .tag = DESplitterPortTagInput}})
                      .child(DTSplitter(Type::FLOAT, "Splitter D", dSplitterID))
                      .connect({.from = {.patch = cSplitterID, .tag = DESplitterPortTagResult},
                                .to = {.patch = dSplitterID, .tag = DESplitterPortTagInput}})
                      .child(DTSplitter(Type::FLOAT, "Splitter E", eSplitterID))
                      .connect({.from = {.patch = dSplitterID, .tag = DESplitterPortTagResult},
                                .to = {.patch = eSplitterID, .tag = DESplitterPortTagInput}});

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c
                                                            settings:{.rendererTimeout = 10}
                                                                test:self
                                                               error:&error];
  XCTAssertNil(error, @"error %@", error.description);

  auto compositionStaticValues = std::make_shared<EvalCompositionStaticValueManager>(testEditor.engine->composition());

  // Build the eval tree
  auto execComposition = testEditor.engine->execComposition();
  std::unique_ptr<EvalContainerInstance> rootContainerInstance = nullptr;
  std::unique_ptr<EvalLayerRootInstance> rootEvalLayer = nullptr;
  auto rootRunLoop = EvalContainerRunLoop(nullptr);
  EvalTreeBuilder::buildRootContainerInstance(rootContainerInstance,
                                              execComposition->root(),
                                              rootEvalLayer,
                                              &rootRunLoop,
                                              compositionStaticValues.get(),
                                              execComposition.get(),
                                              nullptr,
                                              currentFrame);

  // Grab the run loop.
  auto *rootContainer = rootContainerInstance->evalContainer(0);
  auto *runLoop = rootContainer->runLoop();

  // Check that it goes A -> B -> C -> D -> E -> nullptr -> A...
  auto *child = runLoop->nextChildInstanceForEvaluation();
  XCTAssertEqual(child->mainExecPatch()->identifier, aSplitterID, @"First child should be splitter A.");
  ExecPatchEvaluationPriority priority = child->evaluationPriority();

  child = runLoop->nextChildInstanceForEvaluation();
  XCTAssertEqual(child->mainExecPatch()->identifier, bSplitterID, @"Next child should be splitter B.");
  XCTAssertLessThan(child->evaluationPriority(), priority, @"Should have lower priority than previous.");
  priority = child->evaluationPriority();

  child = runLoop->nextChildInstanceForEvaluation();
  XCTAssertEqual(child->mainExecPatch()->identifier, cSplitterID, @"Next child should be splitter C.");
  XCTAssertLessThan(child->evaluationPriority(), priority, @"Should have lower priority than previous.");
  priority = child->evaluationPriority();

  child = runLoop->nextChildInstanceForEvaluation();
  XCTAssertEqual(child->mainExecPatch()->identifier, dSplitterID, @"Next child should be splitter D.");
  XCTAssertLessThan(child->evaluationPriority(), priority, @"Should have lower priority than previous.");
  priority = child->evaluationPriority();

  child = runLoop->nextChildInstanceForEvaluation();
  XCTAssertEqual(child->mainExecPatch()->identifier, eSplitterID, @"Next child should be splitter E.");
  XCTAssertLessThan(child->evaluationPriority(), priority, @"Should have lower priority than previous.");
  priority = child->evaluationPriority();

  child = runLoop->nextChildInstanceForEvaluation();
  XCTAssertEqual(child, nullptr, @"Next child should be null.");

  child = runLoop->nextChildInstanceForEvaluation();
  XCTAssertEqual(child, nullptr, @"Should still be empty since nothing dynamically scheduled again.");
}

@end
