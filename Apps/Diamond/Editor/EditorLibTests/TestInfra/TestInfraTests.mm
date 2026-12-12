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
#import <Model/DEConnectionModel.h>

@interface TestInfraTests : XCTestCase

@end

using namespace diamond::engine;

@implementation TestInfraTests

- (void)testInfra_supportsMathGraphPatches
{
  const ID mathPatchID = 73874;

  DTComposition c = DTComposition(75121).child(DTBuiltinPatch(Type::FLOAT, "+", "builtin.math.add", mathPatchID)
                                                 .inputByIndex(0, static_cast<Float>(2.000))
                                                 .inputByIndex(1, static_cast<Float>(3.000)));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c
                                                            settings:{.stepFirstFrame = NO}
                                                                test:self
                                                               error:&error];
  XCTAssertNil(error, @"error %@", error.description);

  const auto mathPatch = [testEditor.editor.rootInsertionModel.patch.patchGraph findPatchWithIdentifier:mathPatchID];
  const auto inputPort1 = mathPatch.inputs[0];
  const auto inputPort2 = mathPatch.inputs[1];
  const auto outputPort = mathPatch.outputs[0];

  const auto pvm = testEditor.modelController.portValuesManager;
  XCTAssertEqualObjects([pvm readValueForPort:inputPort1 ofPatch:mathPatch],
                        [DEValue valueWithFloat:2.],
                        @"First input of math patch should have value of 2 before evaluation.");
  XCTAssertEqualObjects([pvm readValueForPort:inputPort2 ofPatch:mathPatch],
                        [DEValue valueWithFloat:3.],
                        @"Second input of math patch should have value of 3 before evaluation.");
  XCTAssertEqualObjects([pvm readValueForPort:outputPort ofPatch:mathPatch],
                        [DEValue valueWithFloat:0.],
                        @"Output of math patch should have default value of 0 before evaluation.");

  [testEditor evaluateAndWaitEditorUpdate:self];

  XCTAssertEqualObjects([pvm readValueForPort:inputPort1 ofPatch:mathPatch],
                        [DEValue valueWithFloat:2.],
                        @"First input of math patch should still have value of 2 after evaluation.");
  XCTAssertEqualObjects([pvm readValueForPort:inputPort2 ofPatch:mathPatch],
                        [DEValue valueWithFloat:3.],
                        @"Second input of math patch should still have value of 3 after evaluation.");
  XCTAssertEqualObjects([pvm readValueForPort:outputPort ofPatch:mathPatch],
                        [DEValue valueWithFloat:5.],
                        @"Output of math patch should have computed value of 5 after evaluation.");
}

- (void)testInfra_supportsLocalBroadcastersAndReceivers
{
  const ID a1BroadcasterPatchID = 1001;
  const ID a2BroadcasterPatchID = 1002;
  const ID bBroadcasterPatchID = 1003;
  const ID cBroadcasterPatchID = 1004;
  const ID componentBroadcasterPatchID = 1005;
  const ID a1ReceiverPatchID = 2001;
  const ID a2ReceiverPatchID = 2002;
  const ID a3ReceiverPatchID = 2003;
  const ID b1ReceiverPatchID = 2004;
  const ID d1ReceiverPatchID = 2005;
  const ID componentReceiverPatchID = 2006;

  DTComposition c = DTComposition()
                      // Component has Float A broadcaster that goes to one receiver
                      .mainComponent(DTMainComponent("Component")
                                       .child(DTWirelessBroadcasterPatch(Type::FLOAT, "A", componentBroadcasterPatchID))
                                       .child(DTWirelessReceiverPatch(Type::FLOAT, "A", componentReceiverPatchID)))
                      // Root has Float A broadcaster that goes to two receivers
                      .child(DTWirelessBroadcasterPatch(Type::FLOAT, "A", a1BroadcasterPatchID))
                      .child(DTWirelessReceiverPatch(Type::FLOAT, "A", a1ReceiverPatchID))
                      .child(DTWirelessReceiverPatch(Type::FLOAT, "A", a2ReceiverPatchID))
                      // Root has Integer A broadcaster that goes to one receiver
                      .child(DTWirelessBroadcasterPatch(Type::INTEGER, "A", a2BroadcasterPatchID))
                      .child(DTWirelessReceiverPatch(Type::INTEGER, "A", a3ReceiverPatchID))
                      // Root has Float B broadcaster that goes to one receiver
                      .child(DTWirelessBroadcasterPatch(Type::FLOAT, "B", bBroadcasterPatchID))
                      .child(DTWirelessReceiverPatch(Type::FLOAT, "B", b1ReceiverPatchID))
                      // Root has Float C broadcaster that goes to no receivers
                      .child(DTWirelessBroadcasterPatch(Type::FLOAT, "C", cBroadcasterPatchID))
                      // Root has Float D receiver that has no broadcaster
                      .child(DTWirelessReceiverPatch(Type::INTEGER, "D", d1ReceiverPatchID));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c
                                                            settings:{.stepFirstFrame = NO}
                                                                test:self
                                                               error:&error];
  XCTAssertNil(error, @"error %@", error.description);

  DEPatchGraph *rootPatchGraph = testEditor.editor.rootInsertionModel.patch.patchGraph;

  // Broadcaster A1 should be connected to 2 receivers
  {
    DEPatchInstance *broadcasterPatch = [rootPatchGraph findPatchWithIdentifier:a1BroadcasterPatchID];
    XCTAssertNotNil(broadcasterPatch, @"Unable to find broadcaster patch.");

    DEPatchInstance *receiverPatch1 = [rootPatchGraph findPatchWithIdentifier:a1ReceiverPatchID];
    XCTAssertNotNil(receiverPatch1, @"Unable to find first receiver patch.");
    XCTAssertEqualObjects(
      receiverPatch1.prototype, DEPatchPrototypeWirelessReceiver, @"Receiver patch has wrong prototype.");

    DEPatchInstance *receiverPatch2 = [rootPatchGraph findPatchWithIdentifier:a2ReceiverPatchID];
    XCTAssertNotNil(receiverPatch2, @"Unable to find second receiver patch.");
    XCTAssertEqualObjects(
      receiverPatch2.prototype, DEPatchPrototypeWirelessReceiver, @"Receiver patch has wrong prototype.");

    NSArray<DEConnectionModel *> *connections =
      [rootPatchGraph findConnectionsFromOutputPort:broadcasterPatch.firstOutputPortID];
    XCTAssertEqual(connections.count, 2, @"Broadcaster should have two outgoing connections.");
    for (DEConnectionModel *connection in connections) {
      if (connection.toPatch == receiverPatch1.identifier && connection.toPort == receiverPatch1.firstInputPortID) {
        // Good
      } else if (connection.toPatch == receiverPatch2.identifier &&
                 connection.toPort == receiverPatch2.firstInputPortID) {
        // Good
      } else {
        XCTFail(@"Unexpected connection to patch %llu and port %llu", connection.toPatch, connection.toPort);
      }
    }
  }

  // Broadcaster A2 should be connected to 1 receiver
  {
    DEPatchInstance *broadcasterPatch = [rootPatchGraph findPatchWithIdentifier:a2BroadcasterPatchID];
    XCTAssertNotNil(broadcasterPatch, @"Unable to find broadcaster patch.");

    DEPatchInstance *receiverPatch = [rootPatchGraph findPatchWithIdentifier:a3ReceiverPatchID];
    XCTAssertNotNil(receiverPatch, @"Unable to find first receiver patch.");
    XCTAssertEqualObjects(
      receiverPatch.prototype, DEPatchPrototypeWirelessReceiver, @"Receiver patch has wrong prototype.");

    NSArray<DEConnectionModel *> *connections =
      [rootPatchGraph findConnectionsFromOutputPort:broadcasterPatch.firstOutputPortID];
    XCTAssertEqual(connections.count, 1, @"Broadcaster should have one outgoing connection.");
    DEConnectionModel *connection = connections.firstObject;
    XCTAssertEqual(connection.fromPatch, broadcasterPatch.identifier, @"Connection should go from broadcaster");
    XCTAssertEqual(connection.fromPort, broadcasterPatch.firstOutputPortID, @"Connection should go from broadcaster");
    XCTAssertEqual(connection.toPatch, receiverPatch.identifier, @"Connection should go to receiver");
    XCTAssertEqual(connection.toPort, receiverPatch.firstInputPortID, @"Connection should go to receiver");
  }

  // Broadcaster B should be connected to 1 receiver
  {
    DEPatchInstance *broadcasterPatch = [rootPatchGraph findPatchWithIdentifier:bBroadcasterPatchID];
    XCTAssertNotNil(broadcasterPatch, @"Unable to find broadcaster patch.");

    DEPatchInstance *receiverPatch = [rootPatchGraph findPatchWithIdentifier:b1ReceiverPatchID];
    XCTAssertNotNil(receiverPatch, @"Unable to find first receiver patch.");
    XCTAssertEqualObjects(
      receiverPatch.prototype, DEPatchPrototypeWirelessReceiver, @"Receiver patch has wrong prototype.");

    NSArray<DEConnectionModel *> *connections =
      [rootPatchGraph findConnectionsFromOutputPort:broadcasterPatch.firstOutputPortID];
    XCTAssertEqual(connections.count, 1, @"Broadcaster should have one outgoing connection.");
    DEConnectionModel *connection = connections.firstObject;
    XCTAssertEqual(connection.fromPatch, broadcasterPatch.identifier, @"Connection should go from broadcaster");
    XCTAssertEqual(connection.fromPort, broadcasterPatch.firstOutputPortID, @"Connection should go from broadcaster");
    XCTAssertEqual(connection.toPatch, receiverPatch.identifier, @"Connection should go to receiver");
    XCTAssertEqual(connection.toPort, receiverPatch.firstInputPortID, @"Connection should go to receiver");
  }

  // Broadcaster C should be connected to 0 receivers
  {
    DEPatchInstance *broadcasterPatch = [rootPatchGraph findPatchWithIdentifier:cBroadcasterPatchID];
    XCTAssertNotNil(broadcasterPatch, @"Unable to find broadcaster patch.");

    NSArray<DEConnectionModel *> *connections =
      [rootPatchGraph findConnectionsFromOutputPort:broadcasterPatch.firstOutputPortID];
    XCTAssertEqual(connections.count, 0, @"Broadcaster should have no outgoing connections.");
  }

  // Receiver D should be connected to 0 broadcasters
  {
    DEPatchInstance *receiverPatch = [rootPatchGraph findPatchWithIdentifier:d1ReceiverPatchID];
    XCTAssertNotNil(receiverPatch, @"Unable to find first receiver patch.");
    XCTAssertEqualObjects(
      receiverPatch.prototype, DEPatchPrototypeWirelessReceiver, @"Receiver patch has wrong prototype.");

    DEConnectionModel *connection = [rootPatchGraph findConnectionToInputPort:receiverPatch.firstInputPortID];
    XCTAssertNil(connection, @"Receiver should have no incoming connection.");
  }

  // Component Broadcaster A should be connected to 1 receiver
  {
    DEPatchGraph *componentPatchGraph =
      [testEditor.modelController.composition componentByTestName:@"Component"].patchGraph;

    DEPatchInstance *broadcasterPatch = [componentPatchGraph findPatchWithIdentifier:componentBroadcasterPatchID];
    XCTAssertNotNil(broadcasterPatch, @"Unable to find broadcaster patch.");

    DEPatchInstance *receiverPatch = [componentPatchGraph findPatchWithIdentifier:componentReceiverPatchID];
    XCTAssertNotNil(receiverPatch, @"Unable to find first receiver patch.");
    XCTAssertEqualObjects(
      receiverPatch.prototype, DEPatchPrototypeWirelessReceiver, @"Receiver patch has wrong prototype.");

    NSArray<DEConnectionModel *> *connections =
      [componentPatchGraph findConnectionsFromOutputPort:broadcasterPatch.firstOutputPortID];
    XCTAssertEqual(connections.count, 1, @"Broadcaster should have one outgoing connection.");
    DEConnectionModel *connection = connections.firstObject;
    XCTAssertEqual(connection.fromPatch, broadcasterPatch.identifier, @"Connection should go from broadcaster");
    XCTAssertEqual(connection.fromPort, broadcasterPatch.firstOutputPortID, @"Connection should go from broadcaster");
    XCTAssertEqual(connection.toPatch, receiverPatch.identifier, @"Connection should go to receiver");
    XCTAssertEqual(connection.toPort, receiverPatch.firstInputPortID, @"Connection should go to receiver");
  }
}

@end
