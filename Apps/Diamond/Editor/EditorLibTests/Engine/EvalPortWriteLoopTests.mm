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
#import <diamond/foundation/ExecPatch.h>

using namespace diamond::engine;

@interface EvalPortWriteLoopTests : XCTestCase
@end

@implementation EvalPortWriteLoopTests

- (void)test_writeSetsAndUpdatesSourcePortID
{
  const PortID portID = 1111;
  const PortID alternatePortID = 2222;
  FrameNumber currentFrame = 1;

  // Create a patch with an output port and grab that port.
  const auto builtinRegistry = diamond::engine::getSharedBuiltinRegistry();
  auto execInstance = ExecBuiltinInstance(ExecPatch(Patch {
                                            .identifier = 1000,
                                            .kind = PatchKind::COMPONENT_INSTANCE,
                                            .outputs =
                                              {
                                                Port {
                                                  .identifier = portID,
                                                  .loopBehavior = PortLoopBehavior::Default,
                                                },
                                              },
                                          }),
                                          builtinRegistry);
  auto evalPatch = createTestEvalBuiltinInstance(&execInstance);
  EvalPort *const port = &evalPatch->outputs()[0];

  // Set loop without source ports, confirm source ports set.
  Loop loop = {Value(1.), Value(2.), Value(3.)};
  XCTAssertEqual(loop.at(0).sourcePortID(), IDInvalid);
  XCTAssertEqual((Float)loop.at(0), 1.);
  XCTAssertEqual(loop.at(1).sourcePortID(), IDInvalid);
  XCTAssertEqual((Float)loop.at(1), 2.);
  XCTAssertEqual(loop.at(2).sourcePortID(), IDInvalid);
  XCTAssertEqual((Float)loop.at(2), 3.);
  port->writeLoop(loop, currentFrame, nullptr);
  loop = port->readLoop();
  XCTAssertEqual(loop.at(0).sourcePortID(), portID);
  XCTAssertEqual((Float)loop.at(0), 1.);
  XCTAssertEqual(loop.at(1).sourcePortID(), portID);
  XCTAssertEqual((Float)loop.at(1), 2.);
  XCTAssertEqual(loop.at(2).sourcePortID(), portID);
  XCTAssertEqual((Float)loop.at(2), 3.);

  // Set loop with same values and different source port for one, confirm updated.
  {
    Value updatedValue = Value(2.);
    updatedValue.setSourcePortID(alternatePortID);
    loop[1] = std::move(updatedValue);
    currentFrame++;
  }
  port->writeLoop(loop, currentFrame, nullptr);
  loop = port->readLoop();
  XCTAssertEqual(loop.at(0).sourcePortID(), portID);
  XCTAssertEqual((Float)loop.at(0), 1.);
  XCTAssertEqual(loop.at(1).sourcePortID(), alternatePortID);
  XCTAssertEqual((Float)loop.at(1), 2.);
  XCTAssertEqual(loop.at(2).sourcePortID(), portID);
  XCTAssertEqual((Float)loop.at(2), 3.);

  // Set loop with different value and source port for one, confirm updated.
  {
    Value updatedValue = Value(4.);
    updatedValue.setSourcePortID(alternatePortID);
    loop[2] = std::move(updatedValue);
    currentFrame++;
  }
  port->writeLoop(loop, currentFrame, nullptr);
  loop = port->readLoop();
  XCTAssertEqual(loop.at(0).sourcePortID(), portID);
  XCTAssertEqual((Float)loop.at(0), 1.);
  XCTAssertEqual(loop.at(1).sourcePortID(), alternatePortID);
  XCTAssertEqual((Float)loop.at(1), 2.);
  XCTAssertEqual(loop.at(2).sourcePortID(), alternatePortID);
  XCTAssertEqual((Float)loop.at(2), 4.);

  // Set loop with new values again, confirm source back to port
  {
    loop = {Value(5.), Value(6.), Value(7.)};
    XCTAssertEqual(loop.at(0).sourcePortID(), IDInvalid);
    XCTAssertEqual((Float)loop.at(0), 5.);
    XCTAssertEqual(loop.at(1).sourcePortID(), IDInvalid);
    XCTAssertEqual((Float)loop.at(1), 6.);
    XCTAssertEqual(loop.at(2).sourcePortID(), IDInvalid);
    XCTAssertEqual((Float)loop.at(2), 7.);
    currentFrame++;
  }
  port->writeLoop(loop, currentFrame, nullptr);
  loop = port->readLoop();
  XCTAssertEqual(loop.at(0).sourcePortID(), portID);
  XCTAssertEqual((Float)loop.at(0), 5.);
  XCTAssertEqual(loop.at(1).sourcePortID(), portID);
  XCTAssertEqual((Float)loop.at(1), 6.);
  XCTAssertEqual(loop.at(2).sourcePortID(), portID);
  XCTAssertEqual((Float)loop.at(2), 7.);
}

@end
