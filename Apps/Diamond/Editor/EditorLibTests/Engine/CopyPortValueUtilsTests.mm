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
#import <Engine/evaluation/CopyPortValueUtils.h>
#import <Engine/execution/ExecStaticValueProvider.h>
#import <diamond/foundation/ExecPatch.h>

using namespace diamond::engine;

@interface CopyPortValueUtils : XCTestCase
@end

@implementation CopyPortValueUtils

- (void)test_copyPortValues_singleLoopIndexInputsOnComponent
{
  const FrameNumber currentFrame = 1;

  // Create a set of three ports, with the middle one looping.
  auto execPatch = ExecPatch(Patch {
    .identifier = 1000,
    .kind = PatchKind::COMPONENT_INSTANCE,
    .inputs =
      {
        Port {
          .identifier = 1001,
          .loopBehavior = PortLoopBehavior::Default,
          .typeInfo = {Type::FLOAT},
        },
        Port {
          .identifier = 1002,
          .loopBehavior = PortLoopBehavior::InputLoop,
          .typeInfo = {Type::FLOAT},
        },
        Port {
          .identifier = 1003,
          .loopBehavior = PortLoopBehavior::Default,
          .typeInfo = {Type::FLOAT},
        },
      },
  });
  // Note that these ports will be seen as static and attempt to read from
  // the static value provider, so we have to mark them as delayed so that
  // they will read the dynamic value.
  auto &inputs = execPatch.inputs();
  inputs[0].markAsDelayed();
  inputs[1].markAsDelayed();
  inputs[2].markAsDelayed();

  const auto builtinRegistry = diamond::engine::getSharedBuiltinRegistry();
  auto execInstance = ExecBuiltinInstance(execPatch, builtinRegistry);
  auto evalPatch = createTestEvalBuiltinInstance(&execInstance);
  auto ports = evalPatch->inputs();
  EvalPort *const port0 = &ports[0];
  EvalPort *const port1 = &ports[1];
  EvalPort *const port2 = &ports[2];

  // Empty static value provider to pass to each port value manager.
  DValueMap staticValues = {};
  auto staticValueProvider = std::make_unique<ExecStaticValueProvider>(staticValues);

  // Set initial values in source.
  const Loop sourceLoop0 = Loop {
    Value(1.),
    Value(2.),
    Value(3.),
  };
  port0->writeLoop(sourceLoop0, currentFrame, nullptr);
  const Loop sourceLoop1 = Loop {
    Value(4.),
    Value(5.),
    Value(6.),
  };
  port1->writeLoop(sourceLoop1, currentFrame, nullptr);
  const Loop sourceLoop2 = Loop {
    Value(7.),
    Value(8.),
    Value(9.),
  };
  port2->writeLoop(sourceLoop2, currentFrame, nullptr);

  // Copy specifying a loop index to copy for looped ports.
  const LoopIndex loopIndex = 1;
  copyPortValues(ports, ports, nullptr, currentFrame, false, loopIndex);

  // Confirm!
  const Loop destLoop0 = port0->readLoop();
  XCTAssertEqual(destLoop0, sourceLoop0, @"First port should have full loop.");
  const Loop destLoop1 = port1->readLoop();
  XCTAssertEqual(destLoop1, Loop {sourceLoop1[1]}, @"Middle port should have loop with only value from loopIndex.");
  const Loop destLoop2 = port2->readLoop();
  XCTAssertEqual(destLoop2, sourceLoop2, @"Last port should have full loop.");
}

@end
