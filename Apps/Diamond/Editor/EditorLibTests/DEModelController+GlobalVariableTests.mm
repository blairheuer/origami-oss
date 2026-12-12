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

#import <EditorLib/DEInsertionModel+WirelessMutations.h>
#import <EditorLib/DEModelController.h>
#import <EditorLib/DEPortValuesManager.h>
#import <EditorTestInfra/DERealBuiltinTestCase.h>
#import <EditorTestInfra/DETestEditor.h>
#import <EditorTestInfra/DTComposition.h>
#import <Model/DEComposition+GlobalVariables.h>
#import <Model/DEConnectionModel+Utils.h>
#import <Model/DEGlobalBroadcasterToReceiversState.h>
#import <Model/DEGlobalVariableSyncer.h>
#import <Model/DEPatchEditorData.h>
#import <Model/DEPortEditorData.h>
#import <Model/DEPortModel.h>
#import <Model/DETypeInfo.h>
#import <Model/DETypeInfo+Factories.h>
#import <Model/DEWirelessBroadcastState.h>
#import <Model/DEWirelessReceiverOrigin.h>

using namespace diamond::engine;

@interface DEModelControllerGlobalVariableTests : DERealBuiltinTestCase

@end

@implementation DEModelControllerGlobalVariableTests

- (void)test_ItConnectsAWirelessReceiverToGlobalBroadcasterInSameContainer
{
  const DEIdentifier globalBroadcasterID = 5001;
  const DEIdentifier wirelessReceiverID = 5002;
  const DEIdentifier mainComopnentID = 12352;
  const DEIdentifier instanceComponentID = 56789;
  // Create a composition with a global wireless broadcaster and receiver
  DTComposition c =
    DTComposition(100)
      .mainComponent(
        DTMainComponent("Component A", mainComopnentID)
          .child(DTWirelessBroadcasterPatch(
            Type::FLOAT, "globalBroadcasterA", globalBroadcasterID, DEPatchEditorDataVariableScope::Global))
          .child(DTWirelessReceiverPatch(Type::INTEGER, "wirelessReceiver", wirelessReceiverID)))
      .child(DTPatchComponentInstance("Component A", instanceComponentID));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  DEEditor *editor = testEditor.editor;
  DEComposition *composition = testEditor.modelController.composition;
  DEComponent *componentA = [composition componentByTestName:@"Component A"];
  // Find the broadcaster and receiver in component A
  DEPatchInstance *wirelessReceiver = [componentA findPatchWithIdentifier:wirelessReceiverID];
  DEPatchInstance *globalBroadcaster = [componentA findPatchWithIdentifier:globalBroadcasterID];
  XCTAssertNotNil(wirelessReceiver, @"Unable to find wireless receiver.");
  XCTAssertNotNil(globalBroadcaster, @"Unable to find global broadcaster.");

  DEPatchContainer *mainComponentA = [editor.modelController.composition componentByTestName:@"Component A"];

  // Enter main component
  [editor editMainComponentAndPushOnStack:mainComponentA observingInstance:DEIdentifierInvalid];
  [testEditor evaluateAndWaitEditorUpdate:self];

  // Call the mutation method on the wireless receiver
  DEInsertionModel *im =
    [editor.currentContainerInsertionModel modelWithWirelessReceiver:wirelessReceiverID
                                connectedToGlobalBroadcasterWithType:globalBroadcaster.inputs[0].typeInfo
                                                             andName:globalBroadcaster.name
                                                    withPatchLibrary:self.patchLibrary
                                                andPortValuesManager:testEditor.modelController.portValuesManager
                                                         composition:editor.modelController.composition];

  // Insert the insertion model which should trigger syncGlobalVariables
  XCTAssert([editor insertInsertionModel:im priorityRenderer:nil error:nil],
            @"Insertion model failed if it returned false");

  // Find the new wireless receiver with the mutations
  DEPatchInstance *newWirelessReceiver = [editor.currentContainer findPatchWithIdentifier:wirelessReceiverID];
  XCTAssertNotNil(newWirelessReceiver, @"Unable to find newly modified wireless receiver.");

  DEPortModel *broadcasterPort = [globalBroadcaster wirelessBroadcasterPort];
  DEConnectionModel *correctConnection =
    [DEConnectionModel modelWithFromPortIdentifier:broadcasterPort.identifier
                                 ofPatchIdentifier:globalBroadcaster.identifier
                                  toPortIdentifier:newWirelessReceiver.inputs[0].identifier
                                 ofPatchIdentifier:newWirelessReceiver.identifier];

  // The name of the receiver was changed to match that of the global broadcaster
  XCTAssertEqual(globalBroadcaster.name, newWirelessReceiver.name);
  // The type was changed to match that of the global broadcaster
  XCTAssertEqualObjects(broadcasterPort.typeInfo, newWirelessReceiver.inputs[0].typeInfo);
  // The scope was changed
  XCTAssertEqual(newWirelessReceiver.editorData.variableScope, DEPatchEditorDataVariableScope::Global);
  // The connection was added
  XCTAssertEqualObjects(editor.currentContainer.patchGraph.connections[0], correctConnection);

  // Confirm that the wireless broadcast state is correct and contains the updated receiver to broadcaster map
  DEWirelessBroadcastState *wirelessBroadcastState =
    [editor wirelessBroadcastStateForCurrentContainer:editor.currentContainer];
  NSDictionary<NSNumber *, DEWirelessReceiverOrigin *> *receiverToBroadcasterMap = @{
    @(newWirelessReceiver.identifier) :
      [DEWirelessReceiverOrigin globalBroadcasterWithBroadcasterPatchName:globalBroadcaster.name
                                                 broadcasterPatchTypeInfo:broadcasterPort.typeInfo
                                                                container:componentA.prototype]
  };
  XCTAssertEqualObjects(wirelessBroadcastState.receiverToBroadcasterMap, receiverToBroadcasterMap);
}

- (void)test_ItAddsAnInputPortIfGlobalWirelessBroadcasterIsNotInReceiversContainer
{
  const DEIdentifier globalBroadcasterID = 5001;
  const DEIdentifier wirelessReceiverID = 5002;
  const DEIdentifier mainComponentID = 12345;
  const DEIdentifier instanceComponentID = 56789;
  // Create a composition with a global wireless broadcaster and receiver in different containers
  DTComposition c =
    DTComposition(100)
      .mainComponent(DTMainComponent("Component A", mainComponentID)
                       .child(DTWirelessReceiverPatch(Type::FLOAT, "wirelessReceiver", wirelessReceiverID)))
      .child(DTWirelessBroadcasterPatch(
        Type::FLOAT, "globalBroadcasterRoot", globalBroadcasterID, DEPatchEditorDataVariableScope::Global))
      .child(DTPatchComponentInstance("Component A", instanceComponentID));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  DEEditor *editor = testEditor.editor;
  DEComposition *composition = testEditor.modelController.composition;
  DEComponent *componentA = [composition componentByTestName:@"Component A"];

  // Enter main component
  DEPatchContainer *mainComponentA = [editor.modelController.composition componentByTestName:@"Component A"];
  [editor editMainComponentAndPushOnStack:mainComponentA observingInstance:DEIdentifierInvalid];
  [testEditor evaluateAndWaitEditorUpdate:self];

  // Find the broadcaster in the root
  DEPatchInstance *globalBroadcaster = [composition.root findPatchWithIdentifier:globalBroadcasterID];
  XCTAssertNotNil(globalBroadcaster, @"Unable to find global broadcaster.");

  // Call the mutation method on the wireless receiver
  DEInsertionModel *im =
    [editor.currentContainerInsertionModel modelWithWirelessReceiver:wirelessReceiverID
                                connectedToGlobalBroadcasterWithType:globalBroadcaster.inputs[0].typeInfo
                                                             andName:globalBroadcaster.name
                                                    withPatchLibrary:self.patchLibrary
                                                andPortValuesManager:testEditor.modelController.portValuesManager
                                                         composition:editor.modelController.composition];

  // Insert the insertion model which should trigger syncGlobalVariables on Component A and the root
  XCTAssert([editor insertInsertionModel:im priorityRenderer:nil error:nil],
            @"Insertion model failed if it returned false");

  // Find the new wireless receiver with the mutations
  DEPatchInstance *newWirelessReceiver = [editor.currentContainer findPatchWithIdentifier:wirelessReceiverID];
  XCTAssertNotNil(newWirelessReceiver, @"Unable to find newly modified wireless receiver.");

  // There should now be an exposed input port on the new patch that is acting as a wireless receiver
  XCTAssertEqual(editor.currentContainer.inputs.count, 1);
  DEPortModel *newInput = editor.currentContainer.inputs[0];
  XCTAssertNotNil(newInput, @"Unable to find the new input port.");
  XCTAssertTrue(newInput.editorData.globalVariableProxy);

  // There should also be a new connection from the newly exposed port to the wireless receiver
  DEConnectionModel *correctConnection =
    [DEConnectionModel modelWithFromPortIdentifier:newInput.identifier
                                 ofPatchIdentifier:editor.currentContainer.identifier
                                  toPortIdentifier:newWirelessReceiver.inputs[0].identifier
                                 ofPatchIdentifier:newWirelessReceiver.identifier];
  XCTAssertEqualObjects(editor.currentContainer.patchGraph.connections[0], correctConnection);

  // Confirm that the wireless broadcast state is correct and contains the updated receiver to broadcaster map with the exposed port as the value
  DEWirelessBroadcastState *wirelessBroadcastState =
    [testEditor.editor wirelessBroadcastStateForCurrentContainer:editor.currentContainer];
  NSDictionary<NSNumber *, DEWirelessReceiverOrigin *> *receiverToBroadcasterMap = @{
    @(newWirelessReceiver.identifier) : [DEWirelessReceiverOrigin exposedPortWithPortName:newInput.name
                                                                             portTypeInfo:newInput.typeInfo
                                                                                container:componentA.prototype]
  };
  XCTAssertEqualObjects(wirelessBroadcastState.receiverToBroadcasterMap, receiverToBroadcasterMap);
}

- (void)test_ItConnectsSecondIdenticalReceiverToTheSameSourceAsFirstReceiver
{
  const DEIdentifier globalBroadcasterID = 5001;
  const DEIdentifier firstWirelessReceiverID = 5002;
  const DEIdentifier secondWirelessReceiverID = 5003;
  const DEIdentifier mainComponentID = 12345;
  const DEIdentifier instanceComponentID = 56789;
  // Create a composition with a global wireless broadcaster and receiver in different containers
  DTComposition c =
    DTComposition(100)
      .mainComponent(DTMainComponent("Component A", mainComponentID)
                       .child(DTWirelessReceiverPatch(Type::FLOAT, "wirelessReceiver", firstWirelessReceiverID))
                       .child(DTWirelessReceiverPatch(Type::FLOAT, "wirelessReceiver2", secondWirelessReceiverID)))
      .child(DTWirelessBroadcasterPatch(
        Type::FLOAT, "globalBroadcasterRoot", globalBroadcasterID, DEPatchEditorDataVariableScope::Global))
      .child(DTPatchComponentInstance("Component A", instanceComponentID));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  DEEditor *editor = testEditor.editor;
  DEComposition *composition = testEditor.modelController.composition;
  DEComponent *componentA = [composition componentByTestName:@"Component A"];

  // Enter main component
  DEPatchContainer *mainComponentA = [editor.modelController.composition componentByTestName:@"Component A"];
  [editor editMainComponentAndPushOnStack:mainComponentA observingInstance:DEIdentifierInvalid];
  [testEditor evaluateAndWaitEditorUpdate:self];

  // Find the broadcaster in the root
  DEPatchInstance *globalBroadcaster = [composition.root findPatchWithIdentifier:globalBroadcasterID];
  XCTAssertNotNil(globalBroadcaster, @"Unable to find the global broadcaster.");

  // Call the mutation method on the first wireless receiver
  DEInsertionModel *im1 =
    [editor.currentContainerInsertionModel modelWithWirelessReceiver:firstWirelessReceiverID
                                connectedToGlobalBroadcasterWithType:globalBroadcaster.inputs[0].typeInfo
                                                             andName:globalBroadcaster.name
                                                    withPatchLibrary:self.patchLibrary
                                                andPortValuesManager:testEditor.modelController.portValuesManager
                                                         composition:editor.modelController.composition];

  // Insert the insertion model which should trigger syncGlobalVariables on Component A and the root
  XCTAssert([editor insertInsertionModel:im1 priorityRenderer:nil error:nil],
            @"Insertion model failed if it returned false");

  // Call the mutation method on the second wireless receiver
  DEInsertionModel *im2 =
    [editor.currentContainerInsertionModel modelWithWirelessReceiver:secondWirelessReceiverID
                                connectedToGlobalBroadcasterWithType:globalBroadcaster.inputs[0].typeInfo
                                                             andName:globalBroadcaster.name
                                                    withPatchLibrary:self.patchLibrary
                                                andPortValuesManager:testEditor.modelController.portValuesManager
                                                         composition:editor.modelController.composition];

  // Insert the second insertion model which should trigger syncGlobalVariables on Component A and the root again
  XCTAssert([editor insertInsertionModel:im2 priorityRenderer:nil error:nil],
            @"Insertion model failed if it returned false");

  // Find the new wireless receivers
  DEPatchInstance *wirelessReceiver1 = [editor.currentContainer findPatchWithIdentifier:firstWirelessReceiverID];
  XCTAssertNotNil(wirelessReceiver1, @"Unable to find the first modified wireless receiver.");
  DEPatchInstance *wirelessReceiver2 = [editor.currentContainer findPatchWithIdentifier:secondWirelessReceiverID];
  XCTAssertNotNil(wirelessReceiver2, @"Unable to find the second modified wireless receiver.");
  DEPortModel *newInput = editor.currentContainer.inputs[0];
  XCTAssertNotNil(newInput, @"Unable to find the new input port.");

  // There should also be two new connections from the newly exposed port to the two wireless receivers
  DEConnectionModel *correctConnection1 =
    [DEConnectionModel modelWithFromPortIdentifier:newInput.identifier
                                 ofPatchIdentifier:editor.currentContainer.identifier
                                  toPortIdentifier:wirelessReceiver1.inputs[0].identifier
                                 ofPatchIdentifier:wirelessReceiver1.identifier];
  DEConnectionModel *correctConnection2 =
    [DEConnectionModel modelWithFromPortIdentifier:newInput.identifier
                                 ofPatchIdentifier:editor.currentContainer.identifier
                                  toPortIdentifier:wirelessReceiver2.inputs[0].identifier
                                 ofPatchIdentifier:wirelessReceiver2.identifier];
  XCTAssertTrue([editor.currentContainer.patchGraph.connections containsObject:correctConnection1]);
  XCTAssertTrue([editor.currentContainer.patchGraph.connections containsObject:correctConnection2]);

  // Confirm that the wireless broadcast state is correct and contains the updated receiver to broadcaster map with the exposed port as the value
  DEWirelessBroadcastState *wirelessBroadcastState =
    [editor wirelessBroadcastStateForCurrentContainer:editor.currentContainer];
  NSDictionary<NSNumber *, DEWirelessReceiverOrigin *> *receiverToBroadcasterMap = @{
    @(wirelessReceiver1.identifier) : [DEWirelessReceiverOrigin exposedPortWithPortName:newInput.name
                                                                           portTypeInfo:newInput.typeInfo
                                                                              container:componentA.prototype],
    @(wirelessReceiver2.identifier) : [DEWirelessReceiverOrigin exposedPortWithPortName:newInput.name
                                                                           portTypeInfo:newInput.typeInfo
                                                                              container:componentA.prototype]
  };
  XCTAssertEqualObjects(wirelessBroadcastState.receiverToBroadcasterMap, receiverToBroadcasterMap);
}

- (void)test_ItRemovesUnusedInputPorts
{
  const DEIdentifier globalBroadcasterAID = 5000;
  const DEIdentifier globalBroadcasterRootID = 5001;
  const DEIdentifier wirelessReceiverID = 5002;
  const DEIdentifier inputTag = 101;
  const DEIdentifier mainComponentID = 12345;
  const DEIdentifier instanceComponentID = 56789;

  // Create a composition with two global wireless broadcasters and a receiver
  DTComposition c =
    DTComposition(100)
      .mainComponent(
        DTMainComponent("Component A", mainComponentID)
          .child(DTWirelessReceiverPatch(Type::FLOAT, "wirelessReceiver", wirelessReceiverID))
          .child(DTWirelessBroadcasterPatch(
            Type::FLOAT, "globalBroadcasterA", globalBroadcasterAID, DEPatchEditorDataVariableScope::Global))
          .input({.name = "TestingInput", .tag = inputTag, .type = Type::FLOAT}, Value(1.0)))
      .child(DTWirelessBroadcasterPatch(
        Type::FLOAT, "globalBroadcasterRoot", globalBroadcasterRootID, DEPatchEditorDataVariableScope::Global))
      .child(DTPatchComponentInstance("Component A", instanceComponentID));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  DEEditor *editor = testEditor.editor;
  DEComposition *composition = testEditor.modelController.composition;
  DEComponent *componentA = [composition componentByTestName:@"Component A"];

  // Find the two broadcasters
  DEPatchInstance *globalBroadcasterRoot = [composition.root findPatchWithIdentifier:globalBroadcasterRootID];
  XCTAssertNotNil(globalBroadcasterRoot, @"Unable to find the global broadcaster in the root.");
  DEPatchInstance *globalBroadcasterA = [componentA findPatchWithIdentifier:globalBroadcasterAID];
  XCTAssertNotNil(globalBroadcasterA, @"Unable to find the global broadcaster in component A.");

  // Enter main component
  DEPatchContainer *mainComponentA = [editor.modelController.composition componentByTestName:@"Component A"];
  [editor editMainComponentAndPushOnStack:mainComponentA observingInstance:DEIdentifierInvalid];
  [testEditor evaluateAndWaitEditorUpdate:self];

  // There should be one original input port on the container
  XCTAssertEqual(editor.currentContainer.inputs.count, 1);

  // Call the mutation method on the first wireless receiver
  DEInsertionModel *im1 =
    [editor.currentContainerInsertionModel modelWithWirelessReceiver:wirelessReceiverID
                                connectedToGlobalBroadcasterWithType:globalBroadcasterRoot.inputs[0].typeInfo
                                                             andName:globalBroadcasterRoot.name
                                                    withPatchLibrary:self.patchLibrary
                                                andPortValuesManager:testEditor.modelController.portValuesManager
                                                         composition:editor.modelController.composition];

  // Insert the insertion model which should trigger syncGlobalVariables on Component A and the root
  XCTAssert([editor insertInsertionModel:im1 priorityRenderer:nil error:nil],
            @"Insertion model failed if it returned false");

  // There should be one extra added input port on the container
  XCTAssertEqual(editor.currentContainer.inputs.count, 2);

  // Find the wireless receiver in Component A
  DEPatchInstance *wirelessReceiver = [editor.currentContainer findPatchWithIdentifier:wirelessReceiverID];
  XCTAssertNotNil(wirelessReceiver, @"Unable to find the wireless receiver in Component A.");

  // Check that there is a connection to the exposed port.
  DEPortModel *exposedPort = editor.currentContainer.inputs[1];
  DEConnectionModel *exposedPortConnection =
    [DEConnectionModel modelWithFromPortIdentifier:exposedPort.identifier
                                 ofPatchIdentifier:editor.currentContainer.identifier
                                  toPortIdentifier:wirelessReceiver.inputs[0].identifier
                                 ofPatchIdentifier:wirelessReceiver.identifier];
  XCTAssertTrue([editor.currentContainer.patchGraph.connections containsObject:exposedPortConnection]);

  // Now call the mutation again to try and connect to the global broadcaster in the same container
  DEInsertionModel *im2 =
    [editor.currentContainerInsertionModel modelWithWirelessReceiver:wirelessReceiverID
                                connectedToGlobalBroadcasterWithType:globalBroadcasterA.inputs[0].typeInfo
                                                             andName:globalBroadcasterA.name
                                                    withPatchLibrary:self.patchLibrary
                                                andPortValuesManager:testEditor.modelController.portValuesManager
                                                         composition:editor.modelController.composition];

  // Insert the insertion model which should trigger syncGlobalVariables on Component A
  XCTAssert([editor insertInsertionModel:im2 priorityRenderer:nil error:nil],
            @"Insertion model failed if it returned false");

  // Confirm that the unused input port on the container is removed but not both of the ports
  XCTAssertEqual(editor.currentContainer.inputs.count, 1);
  // The tester input port should still exist
  XCTAssertEqualObjects(editor.currentContainer.inputs[0].name, @"TestingInput");

  // Find the updated wireless receiver in Component A
  wirelessReceiver = [editor.currentContainer findPatchWithIdentifier:wirelessReceiverID];
  XCTAssertNotNil(wirelessReceiver, @"Unable to find the updated wireless receiver in Component A.");

  DEPortModel *broadcasterPort = [globalBroadcasterA wirelessBroadcasterPort];
  DEConnectionModel *broadcasterConnection =
    [DEConnectionModel modelWithFromPortIdentifier:broadcasterPort.identifier
                                 ofPatchIdentifier:globalBroadcasterAID
                                  toPortIdentifier:wirelessReceiver.inputs[0].identifier
                                 ofPatchIdentifier:wirelessReceiver.identifier];

  // Confirm there is a connection between the wireless receiver and broadcaster in the same container
  // and that there is no connection between the wireless receiver and the old exposed port
  XCTAssertTrue([editor.currentContainer.patchGraph.connections containsObject:broadcasterConnection]);
  XCTAssertFalse([editor.currentContainer.patchGraph.connections containsObject:exposedPortConnection]);
}

- (void)test_ItSearchesForAndAddsConnectionsToExposedPortsOnSubcomponents
{
  const DEIdentifier globalBroadcasterID = 5001;
  const DEIdentifier wirelessReceiverAID = 5002;
  const DEIdentifier mainComponentID = 123987;
  const DEIdentifier instanceComponentID = 56789;

  // Create a composition with a global wireless broadcaster and a wireless receiver in a separate container
  DTComposition c =
    DTComposition(100)
      .mainComponent(DTMainComponent("Component A", mainComponentID)
                       .child(DTWirelessReceiverPatch(Type::FLOAT, "globalBroadcaster", wirelessReceiverAID)))
      .child(DTWirelessBroadcasterPatch(
        Type::FLOAT, "globalBroadcaster", globalBroadcasterID, DEPatchEditorDataVariableScope::Global))
      .child(DTPatchComponentInstance("Component A", instanceComponentID));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  DEEditor *editor = testEditor.editor;
  DEComposition *composition = testEditor.modelController.composition;

  // Find the global broadcaster's type info
  DEPatchInstance *globalBroadcaster = [composition.root findPatchWithIdentifier:globalBroadcasterID];
  XCTAssertNotNil(globalBroadcaster, @"Unable to find the global broadcaster in the root.");
  DEPortModel *broadcasterPort = [globalBroadcaster wirelessBroadcasterPort];

  // Enter main component
  DEPatchContainer *mainComponentA = [editor.modelController.composition componentByTestName:@"Component A"];
  [editor editMainComponentAndPushOnStack:mainComponentA observingInstance:DEIdentifierInvalid];
  [testEditor evaluateAndWaitEditorUpdate:self];

  // Call the mutation method on the first wireless receiver to attempt to connect to the global broadcaster in the root.
  DEInsertionModel *im =
    [editor.currentContainerInsertionModel modelWithWirelessReceiver:wirelessReceiverAID
                                connectedToGlobalBroadcasterWithType:broadcasterPort.typeInfo
                                                             andName:globalBroadcaster.name
                                                    withPatchLibrary:self.patchLibrary
                                                andPortValuesManager:testEditor.modelController.portValuesManager
                                                         composition:editor.modelController.composition];

  // Insert the insertion model which should trigger syncGlobalVariables on Component A and the root
  XCTAssert([editor insertInsertionModel:im priorityRenderer:nil error:nil],
            @"Insertion model failed if it returned false");

  // Confirm that the new port is exposed on Component A
  XCTAssertEqual(editor.currentContainer.inputs.count, 1);
  XCTAssertTrue(editor.currentContainer.inputs[0].editorData.globalVariableProxy);
  // Confirm that there is a connection from the receiver to the exposed port in Component A
  // First find the receiver
  DEPatchInstance *wirelessReceiver = [editor.currentContainer findPatchWithIdentifier:wirelessReceiverAID];
  DEConnectionModel *componentAConnection =
    [DEConnectionModel modelWithFromPortIdentifier:editor.currentContainer.inputs[0].identifier
                                 ofPatchIdentifier:editor.currentContainerID
                                  toPortIdentifier:wirelessReceiver.inputs[0].identifier
                                 ofPatchIdentifier:wirelessReceiver.identifier];
  XCTAssertEqual(editor.currentContainer.patchGraph.connections.count, 1);
  XCTAssertTrue([editor.currentContainer.patchGraph.connections containsObject:componentAConnection]);

  // Go back to the root
  [testEditor.editor exitComponent];
  [testEditor evaluateAndWaitEditorUpdate:self];

  // Keep track of the newly modified componentA
  DEPatchInstance *newComponentA = [editor.currentContainer findPatchWithIdentifier:instanceComponentID];

  // There should be a connection from the global broadcaster to the input port
  DEConnectionModel *correctConnection =
    [DEConnectionModel modelWithFromPortIdentifier:broadcasterPort.identifier
                                 ofPatchIdentifier:globalBroadcasterID
                                  toPortIdentifier:newComponentA.inputs[0].identifier
                                 ofPatchIdentifier:instanceComponentID];
  XCTAssertEqual(editor.currentContainer.patchGraph.connections.count, 1);
  XCTAssertEqualObjects(editor.currentContainer.patchGraph.connections[0], correctConnection);
}

- (void)test_ItUpdatesTypeOfAllAssociatedGlobalReceivers
{
  const DEIdentifier globalBroadcasterID = 5001;
  const DEIdentifier wirelessReceiver1ID = 5002;
  const DEIdentifier mainComponentAID = 123987;
  const DEIdentifier instanceComponentAID = 56789;
  const std::string globalVariableName = "myGlobalVariable";

  // Create a composition with a global wireless broadcaster and a wireless receiver in a separate container
  DTComposition c =
    DTComposition(100)
      .mainComponent(DTMainComponent("Component A", mainComponentAID)
                       .child(DTWirelessReceiverPatch(Type::FLOAT, globalVariableName, wirelessReceiver1ID)))
      .child(DTWirelessBroadcasterPatch(
        Type::FLOAT, globalVariableName, globalBroadcasterID, DEPatchEditorDataVariableScope::Global))
      .child(DTPatchComponentInstance("Component A", instanceComponentAID));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  DEEditor *editor = testEditor.editor;

  // Find the broadcaster and component A
  DEPatchInstance *broadcaster = [editor.modelController.composition.root findPatchWithIdentifier:globalBroadcasterID];
  XCTAssertNotNil(broadcaster, @"Unable to find the global broadcaster.");
  DEPatchContainer *componentA = [editor.modelController.composition componentByTestName:@"Component A"];
  XCTAssertNotNil(componentA, @"Unable to find Component A.");

  // First connect the receiver to the broadcaster in the root
  [editor editMainComponentAndPushOnStack:componentA observingInstance:DEIdentifierInvalid];
  [testEditor evaluateAndWaitEditorUpdate:self];

  // Call the mutation method on the wireless receiver to attempt to connect to the global broadcaster in the root.
  DEInsertionModel *im =
    [editor.currentContainerInsertionModel modelWithWirelessReceiver:wirelessReceiver1ID
                                connectedToGlobalBroadcasterWithType:broadcaster.outputs[0].typeInfo
                                                             andName:broadcaster.name
                                                    withPatchLibrary:self.patchLibrary
                                                andPortValuesManager:testEditor.modelController.portValuesManager
                                                         composition:editor.modelController.composition];

  // Insert the insertion model which should trigger syncGlobalVariables on Component A and the root
  XCTAssert([editor insertInsertionModel:im priorityRenderer:nil error:nil],
            @"Insertion model failed if it returned false");

  DEGlobalBroadcasterToReceiversState *globalVariableState =
    [editor.modelController.composition cascadingGlobalVariableState].globalBroadcasterToReceiversState;

  DETypeInfo *newTypeInfo = [DETypeInfo typeInfoWithType:DEValueType::VEC4];
  [editor.modelController updateGlobalReceiversType:globalVariableState
                                 toMatchBroadcaster:broadcaster
                                           withType:newTypeInfo
                                            andName:broadcaster.name
                                       patchLibrary:self.patchLibrary];

  // Grab the new Component A
  DEPatchContainer *newComponentA = editor.currentContainer;
  XCTAssertNotNil(newComponentA, @"Unable to find Component A.");
  // Grab the new global receiver
  DEPatchInstance *newReceiver = [editor.currentContainer findPatchWithIdentifier:wirelessReceiver1ID];
  XCTAssertNotNil(newReceiver, @"Unable to find the new global receiver.");

  // Go back to the root
  [testEditor.editor exitComponent];
  [testEditor evaluateAndWaitEditorUpdate:self];

  // Grab the new broadcaster
  DEPatchInstance *newBroadcaster =
    [editor.modelController.composition.root findPatchWithIdentifier:globalBroadcasterID];
  XCTAssertNotNil(newBroadcaster, @"Unable to find the updated broadcaster in the root.");
  // Grab the new proxy port on Component A
  DEPortModel *newProxyPort =
    [editor.modelController.composition.root findPatchWithIdentifier:instanceComponentAID].inputs[0];
  XCTAssertNotNil(newProxyPort, @"Unable to find the global proxy port on Component A.");

  // Confirm the correct type change for the broadcaster
  XCTAssertEqualObjects(newBroadcaster.outputs[0].typeInfo, newTypeInfo);

  // Confirm there is a connection from the broadcaster to the proxy port
  DEConnectionModel *correctConnection =
    [DEConnectionModel modelWithFromPortIdentifier:newBroadcaster.outputs[0].identifier
                                 ofPatchIdentifier:globalBroadcasterID
                                  toPortIdentifier:newProxyPort.identifier
                                 ofPatchIdentifier:instanceComponentAID];
  XCTAssertEqualObjects(editor.currentContainer.patchGraph.connections[0], correctConnection);
  // Confirm the proxy port has the new correct type
  XCTAssertEqualObjects(newComponentA.inputs[0].typeInfo, newTypeInfo);

  // Confirm the global receiver has the new correct type
  XCTAssertEqualObjects(newReceiver.inputs[0].typeInfo, newTypeInfo);
}

- (void)test_ItUpdatesNameOfAllAssociatedGlobalReceivers
{
  const DEIdentifier globalBroadcasterID = 5001;
  const DEIdentifier wirelessReceiver1ID = 5002;
  const DEIdentifier mainComponentAID = 123987;
  const DEIdentifier instanceComponentAID = 56789;
  const std::string globalVariableName = "myGlobalVariable";

  // Create a composition with a global wireless broadcaster and a wireless receiver in a separate container
  DTComposition c =
    DTComposition(100)
      .mainComponent(DTMainComponent("Component A", mainComponentAID)
                       .child(DTWirelessReceiverPatch(Type::FLOAT, globalVariableName, wirelessReceiver1ID)))
      .child(DTWirelessBroadcasterPatch(
        Type::FLOAT, globalVariableName, globalBroadcasterID, DEPatchEditorDataVariableScope::Global))
      .child(DTPatchComponentInstance("Component A", instanceComponentAID));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  DEEditor *editor = testEditor.editor;

  // Find the broadcaster and component A
  DEPatchInstance *broadcaster = [editor.modelController.composition.root findPatchWithIdentifier:globalBroadcasterID];
  XCTAssertNotNil(broadcaster, @"Unable to find the global broadcaster.");
  DEPatchContainer *componentA = [editor.modelController.composition componentByTestName:@"Component A"];
  XCTAssertNotNil(componentA, @"Unable to find Component A.");

  // First connect the receiver to the broadcaster in the root
  [editor editMainComponentAndPushOnStack:componentA observingInstance:DEIdentifierInvalid];
  [testEditor evaluateAndWaitEditorUpdate:self];

  // Call the mutation method on the wireless receiver to attempt to connect to the global broadcaster in the root.
  DEInsertionModel *im =
    [editor.currentContainerInsertionModel modelWithWirelessReceiver:wirelessReceiver1ID
                                connectedToGlobalBroadcasterWithType:broadcaster.outputs[0].typeInfo
                                                             andName:broadcaster.name
                                                    withPatchLibrary:self.patchLibrary
                                                andPortValuesManager:testEditor.modelController.portValuesManager
                                                         composition:editor.modelController.composition];

  // Insert the insertion model which should trigger syncGlobalVariables on Component A and the root
  XCTAssert([editor insertInsertionModel:im priorityRenderer:nil error:nil],
            @"Insertion model failed if it returned false");

  DEGlobalBroadcasterToReceiversState *globalVariableState =
    [editor.modelController.composition cascadingGlobalVariableState].globalBroadcasterToReceiversState;

  NSString *newGlobalVariableName = @"newGlobalVariableName";
  [editor.modelController updateGlobalReceiversType:globalVariableState
                                 toMatchBroadcaster:broadcaster
                                           withType:[DETypeInfo typeInfoWithType:DEValueType::FLOAT]
                                            andName:newGlobalVariableName
                                       patchLibrary:self.patchLibrary];

  // Grab the new Component A
  DEPatchContainer *newComponentA = editor.currentContainer;
  XCTAssertNotNil(newComponentA, @"Unable to find Component A.");
  // Grab the new global receiver
  DEPatchInstance *newReceiver = [editor.currentContainer findPatchWithIdentifier:wirelessReceiver1ID];
  XCTAssertNotNil(newReceiver, @"Unable to find the new global receiver.");

  // Go back to the root
  [testEditor.editor exitComponent];
  [testEditor evaluateAndWaitEditorUpdate:self];

  // Grab the new broadcaster
  DEPatchInstance *newBroadcaster =
    [editor.modelController.composition.root findPatchWithIdentifier:globalBroadcasterID];
  XCTAssertNotNil(newBroadcaster, @"Unable to find the updated broadcaster in the root.");
  // Grab the new proxy port on Component A
  DEPortModel *newProxyPort =
    [editor.modelController.composition.root findPatchWithIdentifier:instanceComponentAID].inputs[0];
  XCTAssertNotNil(newProxyPort, @"Unable to find the global proxy port on Component A.");

  // Confirm the correct name change for the broadcaster
  XCTAssertEqualObjects(newBroadcaster.name, newGlobalVariableName);

  // Confirm there is a connection from the broadcaster to the proxy port
  DEConnectionModel *correctConnection =
    [DEConnectionModel modelWithFromPortIdentifier:newBroadcaster.outputs[0].identifier
                                 ofPatchIdentifier:globalBroadcasterID
                                  toPortIdentifier:newProxyPort.identifier
                                 ofPatchIdentifier:instanceComponentAID];
  XCTAssertEqualObjects(editor.currentContainer.patchGraph.connections[0], correctConnection);
  // Confirm the proxy port has the new correct name
  XCTAssertEqualObjects(newComponentA.inputs[0].name, newGlobalVariableName);

  // Confirm the global receiver has the new correct name
  XCTAssertEqualObjects(newReceiver.name, newGlobalVariableName);
}

- (void)test_ItUpdatesTypeOfAllAssociatedGlobalReceiversInDifferentComponentInstances
{
  const DEIdentifier globalBroadcasterID = 5001;
  const DEIdentifier wirelessReceiver1ID = 5002;
  const DEIdentifier mainComponentAID = 123987;
  const DEIdentifier instanceComponentAID = 56789;
  const DEIdentifier mainComponentBID = 54321;
  const DEIdentifier instanceComponentBID = 90876;
  const DEIdentifier mainComponentCID = 246810;
  const DEIdentifier instanceComponentCID = 13579;
  const std::string globalVariableName = "myGlobalVariable";

  // Create a composition with a global wireless broadcaster and multiple wireless receivers in different containers/instances of containers
  DTComposition c =
    DTComposition(100)
      .mainComponent(DTMainComponent("Component A", mainComponentAID)
                       .child(DTPatchComponentInstance("Component C", instanceComponentCID)))
      .mainComponent(DTMainComponent("Component B", mainComponentBID)
                       .child(DTPatchComponentInstance("Component C", instanceComponentCID)))
      .mainComponent(DTMainComponent("Component C", mainComponentCID)
                       .child(DTWirelessReceiverPatch(Type::FLOAT, globalVariableName, wirelessReceiver1ID)))
      .child(DTWirelessBroadcasterPatch(
        Type::FLOAT, globalVariableName, globalBroadcasterID, DEPatchEditorDataVariableScope::Global))
      .child(DTPatchComponentInstance("Component A", instanceComponentAID))
      .child(DTPatchComponentInstance("Component B", instanceComponentBID));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  DEEditor *editor = testEditor.editor;

  // Find the broadcaster and components
  DEPatchInstance *broadcaster = [editor.modelController.composition.root findPatchWithIdentifier:globalBroadcasterID];
  XCTAssertNotNil(broadcaster, @"Unable to find the global broadcaster.");
  DEPatchContainer *componentA = [editor.modelController.composition componentByTestName:@"Component A"];
  XCTAssertNotNil(componentA, @"Unable to find Component A.");
  DEPatchContainer *componentB = [editor.modelController.composition componentByTestName:@"Component B"];
  XCTAssertNotNil(componentB, @"Unable to find Component B.");
  DEPatchContainer *componentC = [editor.modelController.composition componentByTestName:@"Component C"];
  XCTAssertNotNil(componentC, @"Unable to find Component C.");

  // Enter Component C
  [editor editMainComponentAndPushOnStack:componentC observingInstance:DEIdentifierInvalid];
  [testEditor evaluateAndWaitEditorUpdate:self];

  // Call the mutation method on the wireless receiver in Component C to attempt to connect to the global broadcaster in the root.
  DEInsertionModel *im =
    [editor.currentContainerInsertionModel modelWithWirelessReceiver:wirelessReceiver1ID
                                connectedToGlobalBroadcasterWithType:broadcaster.outputs[0].typeInfo
                                                             andName:broadcaster.name
                                                    withPatchLibrary:self.patchLibrary
                                                andPortValuesManager:testEditor.modelController.portValuesManager
                                                         composition:editor.modelController.composition];

  // Insert the insertion model which should trigger syncGlobalVariables on all components
  XCTAssert([editor insertInsertionModel:im priorityRenderer:nil error:nil],
            @"Insertion model failed if it returned false");

  // Grab the new proxy port on Component C
  DEPortModel *newProxyPortC = editor.currentContainer.inputs[0];
  XCTAssertNotNil(newProxyPortC, @"Unable to find the global proxy port on Component C.");

  // Go back to the root
  [testEditor.editor exitComponent];
  [testEditor evaluateAndWaitEditorUpdate:self];

  DEGlobalBroadcasterToReceiversState *globalVariableState =
    [editor.modelController.composition cascadingGlobalVariableState].globalBroadcasterToReceiversState;

  DETypeInfo *newTypeInfo = [DETypeInfo typeInfoWithType:DEValueType::VEC4];
  [editor.modelController updateGlobalReceiversType:globalVariableState
                                 toMatchBroadcaster:broadcaster
                                           withType:newTypeInfo
                                            andName:broadcaster.name
                                       patchLibrary:self.patchLibrary];

  // Grab the new Component C
  DEComponent *newMainComponentC = [editor.modelController.composition componentByTestName:@"Component C"];
  XCTAssertNotNil(newMainComponentC, @"Unable to find main instance of Component C.");
  // Grab the new global receiver in Component C
  DEPatchInstance *newReceiverC = [newMainComponentC findPatchWithIdentifier:wirelessReceiver1ID];
  XCTAssertNotNil(newReceiverC, @"Unable to find the new global receiver in Component C.");
  // Grab the new Component A
  DEComponent *newMainComponentA = [editor.modelController.composition componentByTestName:@"Component A"];
  XCTAssertNotNil(newMainComponentA, @"Unable to find main instance of Component A.");
  // Grab the new Component B
  DEComponent *newMainComponentB = [editor.modelController.composition componentByTestName:@"Component B"];
  XCTAssertNotNil(newMainComponentB, @"Unable to find main instance of Component B.");

  // Grab the new broadcaster
  DEPatchInstance *newBroadcaster =
    [editor.modelController.composition.root findPatchWithIdentifier:globalBroadcasterID];
  XCTAssertNotNil(newBroadcaster, @"Unable to find the updated broadcaster in the root.");
  // Grab the new proxy port on Component A
  DEPortModel *newProxyPortA =
    [editor.modelController.composition.root findPatchWithIdentifier:instanceComponentAID].inputs[0];
  XCTAssertNotNil(newProxyPortA, @"Unable to find the global proxy port on Component A.");
  // Grab the new proxy port on Component B
  DEPortModel *newProxyPortB =
    [editor.modelController.composition.root findPatchWithIdentifier:instanceComponentBID].inputs[0];
  XCTAssertNotNil(newProxyPortB, @"Unable to find the global proxy port on Component B.");

  // Confirm the correct type change for the broadcaster
  XCTAssertEqualObjects(newBroadcaster.outputs[0].typeInfo, newTypeInfo);

  // Confirm there is a connection from the broadcaster to the proxy port on Component A
  DEConnectionModel *correctConnection1 =
    [DEConnectionModel modelWithFromPortIdentifier:newBroadcaster.outputs[0].identifier
                                 ofPatchIdentifier:globalBroadcasterID
                                  toPortIdentifier:newProxyPortA.identifier
                                 ofPatchIdentifier:instanceComponentAID];
  XCTAssertTrue([editor.currentContainer.patchGraph.connections containsObject:correctConnection1]);

  // Confirm there is a connection from the broadcaster to the proxy port on Component B
  DEConnectionModel *correctConnection2 =
    [DEConnectionModel modelWithFromPortIdentifier:newBroadcaster.outputs[0].identifier
                                 ofPatchIdentifier:globalBroadcasterID
                                  toPortIdentifier:newProxyPortB.identifier
                                 ofPatchIdentifier:instanceComponentBID];
  XCTAssertTrue([editor.currentContainer.patchGraph.connections containsObject:correctConnection2]);

  // Get the proxy port on the main component of Component A
  DEPortModel *mainProxyPortA = newMainComponentA.inputs[0];
  XCTAssertNotNil(mainProxyPortA, @"Unable to find the global proxy port on main Component A.");
  // Get the proxy port that main Component A reads from its subcomponent C
  DEPortModel *proxyPortCfromA = [newMainComponentA findPatchWithIdentifier:instanceComponentCID].inputs[0];
  XCTAssertNotNil(proxyPortCfromA,
                  @"Unable to find the global proxy port on Component C as a subcomponent of Component A.");

  // Confirm there is a connection from the proxy port on Component A to the proxy port on Component C
  DEConnectionModel *correctConnection3 = [DEConnectionModel modelWithFromPortIdentifier:mainProxyPortA.identifier
                                                                       ofPatchIdentifier:mainComponentAID
                                                                        toPortIdentifier:proxyPortCfromA.identifier
                                                                       ofPatchIdentifier:instanceComponentCID];
  XCTAssertTrue([newMainComponentA.patchGraph.connections containsObject:correctConnection3]);

  // Get the proxy port on the main component of Component B
  DEPortModel *mainProxyPortB = newMainComponentB.inputs[0];
  XCTAssertNotNil(mainProxyPortB, @"Unable to find the global proxy port on main Component B.");
  // Get the proxy port that main Component B reads from its subcomponent C
  DEPortModel *proxyPortCfromB = [newMainComponentB findPatchWithIdentifier:instanceComponentCID].inputs[0];
  XCTAssertNotNil(proxyPortCfromB,
                  @"Unable to find the global proxy port on Component C as a subcomponent of Component B.");

  // Confirm there is a connection from the proxy port on Component A to the proxy port on Component C
  DEConnectionModel *correctConnection4 = [DEConnectionModel modelWithFromPortIdentifier:mainProxyPortB.identifier
                                                                       ofPatchIdentifier:mainComponentBID
                                                                        toPortIdentifier:proxyPortCfromB.identifier
                                                                       ofPatchIdentifier:instanceComponentCID];
  XCTAssertTrue([newMainComponentB.patchGraph.connections containsObject:correctConnection4]);

  // Confirm the proxy port has the new correct type
  XCTAssertEqualObjects(newMainComponentC.inputs[0].typeInfo, newTypeInfo);

  // Confirm the global receiver in Component C has the new correct type
  XCTAssertEqualObjects(newReceiverC.inputs[0].typeInfo, newTypeInfo);
}

@end
