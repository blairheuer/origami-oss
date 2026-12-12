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
#import <EditorTestInfra/EvalPatchInstanceTestUtils.h>
#import <Engine/core/builtins.h>
#import <Engine/evaluation/EvalContainerOutputCombiner.h>
#import <diamond/foundation/ExecPatch.h>
#import <diamond/foundation/Loop.h>

using namespace diamond::engine;

@interface EvalContainerOutputCombinerTests : XCTestCase
@end

@implementation EvalContainerOutputCombinerTests

- (void)test_combineLoops
{
  EvalContainerOutputCombiner outputCombiner;
  auto combinedLoops = outputCombiner.combinedLoops();
  XCTAssertEqual(combinedLoops.size(), 0, @"Combined loops should be empty initially.");

  // Combine three dirty loops and confirm output.
  const auto builtinRegistry = diamond::engine::getSharedBuiltinRegistry();
  auto execInstance = ExecBuiltinInstance(ExecPatch(Patch {
                                            .identifier = 1000,
                                            .kind = PatchKind::COMPONENT_INSTANCE,
                                            .outputs =
                                              {
                                                Port {
                                                  .identifier = 100,
                                                  .loopBehavior = PortLoopBehavior::Default,
                                                },
                                              },
                                          }),
                                          builtinRegistry);
  auto evalPatch = createTestEvalBuiltinInstance(&execInstance);
  EvalPort *port = &evalPatch->outputs()[0];

  const bool dirty = true;
  outputCombiner.combineLoop(port, Loop {Value(1)}, dirty);
  outputCombiner.combineLoop(port, Loop {Value(2)}, dirty);
  outputCombiner.combineLoop(port, Loop {Value(3)}, dirty);
  combinedLoops = outputCombiner.combinedLoops();

  XCTAssertEqual(combinedLoops.size(), 1, @"Combined loops should have one result.");
  const auto expectedLoop = Loop {Value(1), Value(2), Value(3)};
  const auto actualLoop = combinedLoops.at(port);
  XCTAssertEqual(expectedLoop, actualLoop, @"Combined result should be appended in order.");
}

- (void)test_combineOnlyOneDirty
{
  EvalContainerOutputCombiner outputCombiner;
  auto combinedLoops = outputCombiner.combinedLoops();
  XCTAssertEqual(combinedLoops.size(), 0, @"Combined loops should be empty initially.");

  // Combine three loops, only one dirty, and confirm output.
  const auto builtinRegistry = diamond::engine::getSharedBuiltinRegistry();
  auto execInstance = ExecBuiltinInstance(ExecPatch(Patch {
                                            .identifier = 1000,
                                            .kind = PatchKind::COMPONENT_INSTANCE,
                                            .outputs =
                                              {
                                                Port {
                                                  .identifier = 100,
                                                  .loopBehavior = PortLoopBehavior::Default,
                                                },
                                              },
                                          }),
                                          builtinRegistry);
  auto evalPatch = createTestEvalBuiltinInstance(&execInstance);
  EvalPort *port = &evalPatch->outputs()[0];

  const bool notDirty = false;
  const bool dirty = true;
  outputCombiner.combineLoop(port, Loop {Value(1)}, notDirty);
  outputCombiner.combineLoop(port, Loop {Value(2)}, dirty);
  outputCombiner.combineLoop(port, Loop {Value(3)}, notDirty);
  combinedLoops = outputCombiner.combinedLoops();

  XCTAssertEqual(combinedLoops.size(), 1, @"Combined loops should have one result.");
  const auto expectedLoop = Loop {Value(1), Value(2), Value(3)};
  const auto actualLoop = combinedLoops.at(port);
  XCTAssertEqual(expectedLoop, actualLoop, @"Combined result should be appended in order.");
}

- (void)test_combineNoneDirty
{
  EvalContainerOutputCombiner outputCombiner;
  auto combinedLoops = outputCombiner.combinedLoops();
  XCTAssertEqual(combinedLoops.size(), 0, @"Combined loops should be empty initially.");

  // Combine three loops, none dirty, and confirm no output.
  const auto builtinRegistry = diamond::engine::getSharedBuiltinRegistry();
  auto execInstance = ExecBuiltinInstance(ExecPatch(Patch {
                                            .identifier = 1000,
                                            .kind = PatchKind::COMPONENT_INSTANCE,
                                            .outputs =
                                              {
                                                Port {
                                                  .identifier = 100,
                                                  .loopBehavior = PortLoopBehavior::Default,
                                                },
                                              },
                                          }),
                                          builtinRegistry);
  auto evalPatch = createTestEvalBuiltinInstance(&execInstance);
  EvalPort *port = &evalPatch->outputs()[0];

  const bool notDirty = false;
  outputCombiner.combineLoop(port, Loop {Value(1)}, notDirty);
  outputCombiner.combineLoop(port, Loop {Value(2)}, notDirty);
  outputCombiner.combineLoop(port, Loop {Value(3)}, notDirty);
  combinedLoops = outputCombiner.combinedLoops();

  XCTAssertEqual(combinedLoops.size(), 0, @"Combined loops should be empty when no loops were dirty.");
}

- (void)test_combineNoneDirtyButForceDirty
{
  EvalContainerOutputCombiner outputCombiner;
  auto combinedLoops = outputCombiner.combinedLoops();
  XCTAssertEqual(combinedLoops.size(), 0, @"Combined loops should be empty initially.");

  // Combine three loops, none dirty, and confirm no output.
  const auto builtinRegistry = diamond::engine::getSharedBuiltinRegistry();
  auto execInstance = ExecBuiltinInstance(ExecPatch(Patch {
                                            .identifier = 1000,
                                            .kind = PatchKind::COMPONENT_INSTANCE,
                                            .outputs =
                                              {
                                                Port {
                                                  .identifier = 100,
                                                  .loopBehavior = PortLoopBehavior::Default,
                                                },
                                              },
                                          }),
                                          builtinRegistry);
  auto evalPatch = createTestEvalBuiltinInstance(&execInstance);
  EvalPort *port = &evalPatch->outputs()[0];

  const bool notDirty = false;
  outputCombiner.combineLoop(port, Loop {Value(1)}, notDirty);
  outputCombiner.combineLoop(port, Loop {Value(2)}, notDirty);
  outputCombiner.combineLoop(port, Loop {Value(3)}, notDirty);
  combinedLoops = outputCombiner.combinedLoops(true);

  XCTAssertEqual(combinedLoops.size(), 1, @"Combined loops should have one result.");
  const auto expectedLoop = Loop {Value(1), Value(2), Value(3)};
  const auto actualLoop = combinedLoops.at(port);
  XCTAssertEqual(expectedLoop, actualLoop, @"Combined result should be appended in order.");
}

- (void)test_combineMultiplePorts
{
  EvalContainerOutputCombiner outputCombiner;
  auto combinedLoops = outputCombiner.combinedLoops();
  XCTAssertEqual(combinedLoops.size(), 0, @"Combined loops should be empty initially.");

  // Combine two loops on two ports and confirm output.
  const auto builtinRegistry = diamond::engine::getSharedBuiltinRegistry();
  auto execInstance = ExecBuiltinInstance(ExecPatch(Patch {
                                            .identifier = 1000,
                                            .kind = PatchKind::COMPONENT_INSTANCE,
                                            .outputs =
                                              {
                                                Port {
                                                  .identifier = 100,
                                                  .loopBehavior = PortLoopBehavior::Default,
                                                },
                                                Port {
                                                  .identifier = 200,
                                                  .loopBehavior = PortLoopBehavior::Default,
                                                },
                                              },
                                          }),
                                          builtinRegistry);
  auto evalPatch = createTestEvalBuiltinInstance(&execInstance);
  EvalPort *portA = &evalPatch->outputs()[0];
  EvalPort *portB = &evalPatch->outputs()[1];

  const bool dirty = true;
  outputCombiner.combineLoop(portA, Loop {Value(1)}, dirty);
  outputCombiner.combineLoop(portA, Loop {Value(2)}, dirty);
  outputCombiner.combineLoop(portB, Loop {Value(3)}, dirty);
  outputCombiner.combineLoop(portB, Loop {Value(4)}, dirty);
  combinedLoops = outputCombiner.combinedLoops();

  XCTAssertEqual(combinedLoops.size(), 2, @"Combined loops should have two results.");
  const auto expectedLoopA = Loop {Value(1), Value(2)};
  const auto actualLoopA = combinedLoops.at(portA);
  XCTAssertEqual(expectedLoopA, actualLoopA, @"Combined result should be appended in order.");
  const auto expectedLoopB = Loop {Value(3), Value(4)};
  const auto actualLoopB = combinedLoops.at(portB);
  XCTAssertEqual(expectedLoopB, actualLoopB, @"Combined result should be appended in order.");
}

@end
