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

#include <diamond/foundation/ExecPort.h>
#include <diamond/foundation/value.h>
#include <diamond/utils/dflags.h>

@interface ExecPortTests : XCTestCase
@end

using namespace diamond::engine;

@implementation ExecPortTests

- (void)testBuiltinPortDoesLoopPatch {
  // NOTE: Ports on builtins should always loop the patch regardless of
  // underlying settings since there is no concept of passing through a value to
  // the inside of a builtin at the moment.

  // PortLoopBehavior::Default should loop builtins. See note above.
  Port port = Port{
      .identifier = 100,
      .loopBehavior = PortLoopBehavior::Default,
  };
  PatchID patchID = 10;
  XCTAssertTrue(
      ExecPort(port, true, PatchKind::BUILTIN, patchID).doesLoopPatch());
  XCTAssertTrue(ExecPort(port, true, PatchKind::BUILTIN_INSTANCE, patchID)
                    .doesLoopPatch());

  // PortLoopBehavior::InputPassthrough should loop builtins. See note above.
  port = Port{
      .identifier = 100,
      .loopBehavior = PortLoopBehavior::InputPassthrough,
  };
  XCTAssertTrue(
      ExecPort(port, true, PatchKind::BUILTIN, patchID).doesLoopPatch());
  XCTAssertTrue(ExecPort(port, true, PatchKind::BUILTIN_INSTANCE, patchID)
                    .doesLoopPatch());

  // PortLoopBehavior::InputLoop should loop builtins. See note above.
  port = Port{
      .identifier = 100,
      .loopBehavior = PortLoopBehavior::InputLoop,
  };
  XCTAssertTrue(
      ExecPort(port, true, PatchKind::BUILTIN, patchID).doesLoopPatch());
  XCTAssertTrue(ExecPort(port, true, PatchKind::BUILTIN_INSTANCE, patchID)
                    .doesLoopPatch());
}

- (void)testComponentPortDoesLoopPatch_patchDoesNotUseInputLoopBehaviors {
  // NOTE: PortLoopBehavior values should NOT affect result when
  // patchUseInputLoopBehaviors is false!

  // Should always loop when patchUseInputLoopBehaviors is false, so should loop
  // despite PortLoopBehavior::Default.
  Port port = Port{
      .identifier = 100,
      .loopBehavior = PortLoopBehavior::Default,
  };
  PatchID patchID = 10;
  XCTAssertTrue(ExecPort(port, true, PatchKind::COMPONENT, patchID, false)
                    .doesLoopPatch());
  XCTAssertTrue(
      ExecPort(port, true, PatchKind::COMPONENT_INSTANCE, patchID, false)
          .doesLoopPatch());

  // Should always loop when patchUseInputLoopBehaviors is false, so should loop
  // despite PortLoopBehavior::InputPassthrough.
  port = Port{
      .identifier = 100,
      .loopBehavior = PortLoopBehavior::InputPassthrough,
  };
  XCTAssertTrue(ExecPort(port, true, PatchKind::COMPONENT, patchID, false)
                    .doesLoopPatch());
  XCTAssertTrue(
      ExecPort(port, true, PatchKind::COMPONENT_INSTANCE, patchID, false)
          .doesLoopPatch());

  // Should always loop when patchUseInputLoopBehaviors is false, so should
  // still loop with PortLoopBehavior::InputLoop.
  port = Port{
      .identifier = 100,
      .loopBehavior = PortLoopBehavior::InputLoop,
  };
  XCTAssertTrue(ExecPort(port, true, PatchKind::COMPONENT, patchID, false)
                    .doesLoopPatch());
  XCTAssertTrue(
      ExecPort(port, true, PatchKind::COMPONENT_INSTANCE, patchID, false)
          .doesLoopPatch());
}

- (void)testComponentPortDoesLoopPatch_patchUsesInputLoopBehaviors {
  // NOTE: PortLoopBehavior values should affect result when
  // patchUseInputLoopBehaviors is true!

  // PortLoopBehavior::Default should result in
  // PortLoopBehavior::InputPassthrough which should not loop components.
  Port port = Port{
      .identifier = 100,
      .loopBehavior = PortLoopBehavior::Default,
  };
  PatchID patchID = 10;
  XCTAssertFalse(ExecPort(port, true, PatchKind::COMPONENT, patchID, true)
                     .doesLoopPatch());
  XCTAssertFalse(
      ExecPort(port, true, PatchKind::COMPONENT_INSTANCE, patchID, true)
          .doesLoopPatch());

  // PortLoopBehavior::InputPassthrough should not loop components.
  port = Port{
      .identifier = 100,
      .loopBehavior = PortLoopBehavior::InputPassthrough,
  };
  XCTAssertFalse(ExecPort(port, true, PatchKind::COMPONENT, patchID, true)
                     .doesLoopPatch());
  XCTAssertFalse(
      ExecPort(port, true, PatchKind::COMPONENT_INSTANCE, patchID, true)
          .doesLoopPatch());

  // PortLoopBehavior::InputLoop should loop components.
  port = Port{
      .identifier = 100,
      .loopBehavior = PortLoopBehavior::InputLoop,
  };
  XCTAssertTrue(ExecPort(port, true, PatchKind::COMPONENT, patchID, true)
                    .doesLoopPatch());
  XCTAssertTrue(
      ExecPort(port, true, PatchKind::COMPONENT_INSTANCE, patchID, true)
          .doesLoopPatch());
}

- (void)testOutputPortDoesNotLoopPatch {
  // NOTE: Output ports should never be considered to loop the patch since only
  // inputs can do that.

  // PortLoopBehavior::Default should never loop output port.
  Port port = Port{
      .identifier = 100,
      .loopBehavior = PortLoopBehavior::Default,
  };
  PatchID patchID = 10;
  XCTAssertFalse(
      ExecPort(port, false, PatchKind::BUILTIN, patchID).doesLoopPatch());
  XCTAssertFalse(ExecPort(port, false, PatchKind::BUILTIN_INSTANCE, patchID)
                     .doesLoopPatch());
  XCTAssertFalse(
      ExecPort(port, false, PatchKind::COMPONENT, patchID).doesLoopPatch());
  XCTAssertFalse(ExecPort(port, false, PatchKind::COMPONENT_INSTANCE, patchID)
                     .doesLoopPatch());

  // PortLoopBehavior::InputPassthrough should never loop output port.
  port = Port{
      .identifier = 100,
      .loopBehavior = PortLoopBehavior::InputPassthrough,
  };
  XCTAssertFalse(
      ExecPort(port, false, PatchKind::BUILTIN, patchID).doesLoopPatch());
  XCTAssertFalse(ExecPort(port, false, PatchKind::BUILTIN_INSTANCE, patchID)
                     .doesLoopPatch());
  XCTAssertFalse(
      ExecPort(port, false, PatchKind::COMPONENT, patchID).doesLoopPatch());
  XCTAssertFalse(ExecPort(port, false, PatchKind::COMPONENT_INSTANCE, patchID)
                     .doesLoopPatch());

  // PortLoopBehavior::InputLoop should never loop output port.
  port = Port{
      .identifier = 100,
      .loopBehavior = PortLoopBehavior::InputLoop,
  };
  XCTAssertFalse(
      ExecPort(port, false, PatchKind::BUILTIN, patchID).doesLoopPatch());
  XCTAssertFalse(ExecPort(port, false, PatchKind::BUILTIN_INSTANCE, patchID)
                     .doesLoopPatch());
  XCTAssertFalse(
      ExecPort(port, false, PatchKind::COMPONENT, patchID).doesLoopPatch());
  XCTAssertFalse(ExecPort(port, false, PatchKind::COMPONENT_INSTANCE, patchID)
                     .doesLoopPatch());
}

- (void)testSourcePortID {
  // Only test where source ports are enabled.
  if (!diamond::flags::trackValueSourcePorts()) {
    return;
  }

  const PortID portID = 1000;

  const TypeInfo typeInfo = TypeInfo{
      Type::FLOAT,
      SubtypeFloat::Generic,
      TypeInfo::MinimumValue(0.0),
      TypeInfo::MaximumValue(1.0),
      TypeInfo::AutoSentinelValue(10000)};

  const Port port = Port{
      .identifier = portID,
      .defaultValue = Value(2.0),
      .typeInfo = typeInfo,
  };

  PatchID patchID = 10;
  const ExecPort execPort = ExecPort(port, false, PatchKind::BUILTIN, patchID);

  XCTAssertEqual(
      (Float)port.defaultValue,
      (Float)execPort.defaultValue().at(0),
      @"Default value changed.");
  XCTAssertEqual(
      execPort.defaultValue().at(0).sourcePortID(),
      portID,
      @"Default value source port not set.");

  XCTAssertEqual(
      (Float)*typeInfo.minimumValue,
      (Float)*execPort.typeInfo().minimumValue,
      @"Minimum value changed.");
  XCTAssertEqual(
      execPort.typeInfo().minimumValue->sourcePortID(),
      portID,
      @"Minimum value source port not set.");

  XCTAssertEqual(
      (Float)*typeInfo.maximumValue,
      (Float)*execPort.typeInfo().maximumValue,
      @"Maximum value changed.");
  XCTAssertEqual(
      execPort.typeInfo().maximumValue->sourcePortID(),
      portID,
      @"Maximum value source port not set.");

  XCTAssertEqual(
      (Float)*typeInfo.autoSentinelValue,
      (Float)*execPort.typeInfo().autoSentinelValue,
      @"Auto Sentinel value changed.");
  XCTAssertEqual(
      execPort.typeInfo().autoSentinelValue->sourcePortID(),
      portID,
      @"Auto Sentinel value source port not set.");
}

@end
