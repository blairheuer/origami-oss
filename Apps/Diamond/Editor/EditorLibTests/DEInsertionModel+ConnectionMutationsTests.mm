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

#import <OCMock/OCMock.h>
#import <XCTest/XCTest.h>

#import <EditorLib/DEEditorFocus+Constructors.h>
#import <EditorLib/DEEditorFocus+Helpers.h>
#import <EditorLib/DEInsertionModel+ConnectionMutations.h>
#import <EditorLib/DEInsertionModel+Mutations.h>
#import <EditorTestInfra/DEPatchLibrary+TestUtils.h>
#import <EditorTestInfra/DETestEditor.h>
#import <EditorTestInfra/DTComposition.h>
#import <Model/DEConnectionModel.h>
#import <Model/DEConnectionModel+Utils.h>
#import <Model/DEPatchGraph.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEPatchModel+Utils.h>
#import <Model/DEPortModel.h>

using namespace diamond::engine;

@interface DEInsertionModel_ConnectionMutationsTests : XCTestCase
@end

@implementation DEInsertionModel_ConnectionMutationsTests {
  DEPatchLibrary *_patchLibrary;
}

- (void)setUp
{
  [super setUp];
  _patchLibrary = [DEPatchLibrary readOnlyTestPatchLibrary];
}

#pragma mark - addConnectionToPort:fromPort:

- (void)test_addConnectionToPort_CreatesConnectionBetweenTwoPatches
{
  // Arrange: Create a composition with an Interaction patch and an Add patch
  const DEIdentifier kInteractionPatchID = 1000;
  const DEIdentifier kAddPatchID = 2000;

  DERoot *const root =
    DTComposition(100)
      .child(DTBuiltinPatch(
        Type::FLOAT, "Interaction", diamond::fromNSString(DEPatchPrototypeInteraction), kInteractionPatchID))
      .child(DTBuiltinPatch(Type::FLOAT, "Plus", diamond::fromNSString(DEPatchPrototypeAdd), kAddPatchID))
      .buildCompositionAndValues(_patchLibrary)
      .composition.root;

  DEInsertionModel *im = [DEInsertionModel modelWithPatch:root];

  // Get port identifiers
  DEPatchInstance *interactionPatch = [root findPatchWithIdentifier:kInteractionPatchID];
  DEPatchInstance *addPatch = [root findPatchWithIdentifier:kAddPatchID];
  XCTAssertNotNil(interactionPatch, @"Interaction patch should exist");
  XCTAssertNotNil(addPatch, @"Add patch should exist");

  DEPortModel *outputPort = interactionPatch.outputs.firstObject;
  DEPortModel *inputPort = addPatch.inputs.firstObject;
  XCTAssertNotNil(outputPort, @"Output port should exist");
  XCTAssertNotNil(inputPort, @"Input port should exist");

  // Act: Add a connection from the Interaction output to the Add input
  DEInsertionModel *result = [im addConnectionToPort:inputPort.identifier fromPort:outputPort.identifier];

  // Assert: The resulting model should have the connection
  XCTAssertNotNil(result, @"Result insertion model should not be nil");
  DEConnectionModel *connection = [result.patch findConnectionToInputPort:inputPort.identifier];
  XCTAssertNotNil(connection, @"Connection should exist after adding");
  XCTAssertEqual(connection.fromPort, outputPort.identifier, @"Connection fromPort should match the output port");
  XCTAssertEqual(connection.toPort, inputPort.identifier, @"Connection toPort should match the input port");
  XCTAssertEqual(connection.fromPatch, kInteractionPatchID, @"Connection fromPatch should match the interaction patch");
  XCTAssertEqual(connection.toPatch, kAddPatchID, @"Connection toPatch should match the add patch");
}

- (void)test_addConnectionToPort_DoesNotModifyOriginalModel
{
  // Arrange
  const DEIdentifier kInteractionPatchID = 1000;
  const DEIdentifier kAddPatchID = 2000;

  DERoot *const root =
    DTComposition(100)
      .child(DTBuiltinPatch(
        Type::FLOAT, "Interaction", diamond::fromNSString(DEPatchPrototypeInteraction), kInteractionPatchID))
      .child(DTBuiltinPatch(Type::FLOAT, "Plus", diamond::fromNSString(DEPatchPrototypeAdd), kAddPatchID))
      .buildCompositionAndValues(_patchLibrary)
      .composition.root;

  DEInsertionModel *im = [DEInsertionModel modelWithPatch:root];

  DEPatchInstance *interactionPatch = [root findPatchWithIdentifier:kInteractionPatchID];
  DEPatchInstance *addPatch = [root findPatchWithIdentifier:kAddPatchID];
  DEPortModel *outputPort = interactionPatch.outputs.firstObject;
  DEPortModel *inputPort = addPatch.inputs.firstObject;

  NSUInteger originalConnectionCount = root.patchGraph.connections.count;

  // Act
  DEInsertionModel *result = [im addConnectionToPort:inputPort.identifier fromPort:outputPort.identifier];

  // Assert: Original model should be unchanged (immutable pattern)
  XCTAssertNotEqual(im, result, @"Result should be a new insertion model, not the same object");
  XCTAssertEqual(im.patch.patchGraph.connections.count,
                 originalConnectionCount,
                 @"Original model connection count should be unchanged");
}

- (void)test_addConnectionToPort_MultipleConnectionsCanBeAdded
{
  // Arrange: Create a composition with one source and two destination patches
  const DEIdentifier kInteractionPatchID = 1000;
  const DEIdentifier kAddPatchID = 2000;
  const DEIdentifier kSplitterPatchID = 3000;

  DERoot *const root =
    DTComposition(100)
      .child(DTBuiltinPatch(
        Type::FLOAT, "Interaction", diamond::fromNSString(DEPatchPrototypeInteraction), kInteractionPatchID))
      .child(DTBuiltinPatch(Type::FLOAT, "Plus", diamond::fromNSString(DEPatchPrototypeAdd), kAddPatchID))
      .child(DTSplitter(Type::FLOAT, "Splitter", kSplitterPatchID))
      .buildCompositionAndValues(_patchLibrary)
      .composition.root;

  DEInsertionModel *im = [DEInsertionModel modelWithPatch:root];

  DEPatchInstance *interactionPatch = [root findPatchWithIdentifier:kInteractionPatchID];
  DEPatchInstance *addPatch = [root findPatchWithIdentifier:kAddPatchID];
  DEPatchInstance *splitterPatch = [root findPatchWithIdentifier:kSplitterPatchID];

  DEPortModel *outputPort = interactionPatch.outputs.firstObject;
  DEPortModel *addInputPort = addPatch.inputs.firstObject;
  DEPortModel *splitterInputPort = splitterPatch.inputs.firstObject;

  // Act: Add two connections from the same output
  DEInsertionModel *afterFirst = [im addConnectionToPort:addInputPort.identifier fromPort:outputPort.identifier];
  DEInsertionModel *afterSecond = [afterFirst addConnectionToPort:splitterInputPort.identifier
                                                         fromPort:outputPort.identifier];

  // Assert: Both connections should exist
  DEConnectionModel *conn1 = [afterSecond.patch findConnectionToInputPort:addInputPort.identifier];
  DEConnectionModel *conn2 = [afterSecond.patch findConnectionToInputPort:splitterInputPort.identifier];
  XCTAssertNotNil(conn1, @"First connection should exist");
  XCTAssertNotNil(conn2, @"Second connection should exist");
  XCTAssertEqual(conn1.fromPort, outputPort.identifier, @"First connection should come from the interaction output");
  XCTAssertEqual(conn2.fromPort, outputPort.identifier, @"Second connection should come from the interaction output");
}

#pragma mark - findPatchForPort: (tested indirectly through addConnectionToPort)

- (void)test_addConnectionToPort_CorrectlyResolvesPatches
{
  // Arrange: Create a composition with two patches and verify the connection
  // correctly identifies the owning patches of the ports
  const DEIdentifier kPatch1ID = 1000;
  const DEIdentifier kPatch2ID = 2000;

  DERoot *const root =
    DTComposition(100)
      .child(DTBuiltinPatch(Type::FLOAT, "Patch1", diamond::fromNSString(DEPatchPrototypeInteraction), kPatch1ID))
      .child(DTBuiltinPatch(Type::FLOAT, "Patch2", diamond::fromNSString(DEPatchPrototypeAdd), kPatch2ID))
      .buildCompositionAndValues(_patchLibrary)
      .composition.root;

  DEInsertionModel *im = [DEInsertionModel modelWithPatch:root];

  DEPatchInstance *patch1 = [root findPatchWithIdentifier:kPatch1ID];
  DEPatchInstance *patch2 = [root findPatchWithIdentifier:kPatch2ID];
  DEPortModel *fromPort = patch1.outputs.firstObject;
  DEPortModel *toPort = patch2.inputs.firstObject;

  // Act
  DEInsertionModel *result = [im addConnectionToPort:toPort.identifier fromPort:fromPort.identifier];

  // Assert: The connection should have the correct patch identifiers
  DEConnectionModel *connection = [result.patch findConnectionToInputPort:toPort.identifier];
  XCTAssertNotNil(connection, @"Connection should exist");
  XCTAssertEqual(connection.fromPatch, kPatch1ID, @"fromPatch should be resolved to patch1");
  XCTAssertEqual(connection.toPatch, kPatch2ID, @"toPatch should be resolved to patch2");
}

#pragma mark - addConnectionsToLayerPorts: integration test

- (void)test_addConnectionsToLayerPorts_WhenNoBindingExists_CallsNewBindingBlock
{
  // Arrange: Create a composition with a screen and rectangle (no pre-existing bindings)
  DTComposition c = DTComposition(1000).child(
    DTScreen(2000).child(DTRectangle(3000).position(DTAbsolute(100, 100)).size(DTSize(100, 100))));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"Error creating test editor: %@", error.description);

  DEEditor *editor = testEditor.editor;
  [editor setFocus:[DEEditorFocus layerPatch:3000]];

  DEInsertionModel *im = [editor rootInsertionModel];

  DEPatchInstance *rectPatch = [im.patch findPatchWithIdentifier:3000];
  XCTAssertNotNil(rectPatch, @"Rectangle patch should exist");

  DEPortModel *port = rectPatch.inputs.firstObject;
  XCTAssertNotNil(port, @"Port should exist");

  DPair<DEPortModel *, DEPatchInstance *> *pair = [[DPair alloc] initWithFirst:port second:rectPatch];

  // Mock the editor controller interface
  id mockEditor = OCMProtocolMock(@protocol(DEEditorControllerInterface));
  DEEditorConnectionManager *connectionManager =
    [[DEEditorConnectionManager alloc] initWithPortValuesManager:editor.modelController.portValuesManager];
  OCMStub([mockEditor connectionManager]).andReturn(connectionManager);

  // Act: Call with both blocks provided — newBindingBlock should be called since no binding exists
  __block BOOL newBindingBlockCalled = NO;
  __block BOOL alreadyExistsBlockCalled = NO;

  DEInsertionModel *result = [im addConnectionsToLayerPorts:@[ pair ]
    component:NSNotFound
    canvasState:nil
    editor:mockEditor
    position:CGPointMake(100, 100)
    bindingsState:testEditor.bindingsState
    patchLibrary:testEditor.patchLibrary
    alreadyExistsBlock:^(DEInsertionModel *updatedIm, DEIdentifier bindingPatchId) {
      alreadyExistsBlockCalled = YES;
    }
    newBindingBlock:^(DEInsertionModel *updatedIm, DEIdentifier bindingPatchId, DEPortModel *boundPort) {
      newBindingBlockCalled = YES;
    }];

  // Assert: newBindingBlock should be called (no pre-existing binding)
  XCTAssertTrue(newBindingBlockCalled, @"New binding block should be called when no binding exists");
  XCTAssertFalse(alreadyExistsBlockCalled, @"Already exists block should NOT be called when no binding exists");
  XCTAssertNotNil(result, @"Result should not be nil");
  [mockEditor stopMocking];
}

- (void)test_addConnectionsToLayerPorts_WhenNilBlocks_DoesNotCrash
{
  // Arrange: Create a composition with a screen and rectangle
  DTComposition c = DTComposition(1000).child(
    DTScreen(2000).child(DTRectangle(3000).position(DTAbsolute(100, 100)).size(DTSize(100, 100))));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"Error creating test editor: %@", error.description);

  DEEditor *editor = testEditor.editor;
  [editor setFocus:[DEEditorFocus layerPatch:3000]];

  DEInsertionModel *im = [editor rootInsertionModel];
  DEPatchInstance *rectPatch = [im.patch findPatchWithIdentifier:3000];
  DEPortModel *port = rectPatch.inputs.firstObject;

  DPair<DEPortModel *, DEPatchInstance *> *pair = [[DPair alloc] initWithFirst:port second:rectPatch];

  // Mock the editor controller interface with a connection manager
  id mockEditor = OCMProtocolMock(@protocol(DEEditorControllerInterface));
  DEEditorConnectionManager *connectionManager =
    [[DEEditorConnectionManager alloc] initWithPortValuesManager:editor.modelController.portValuesManager];
  OCMStub([mockEditor connectionManager]).andReturn(connectionManager);

  // Act: Call with nil blocks - should not crash
  DEInsertionModel *result = [im addConnectionsToLayerPorts:@[ pair ]
                                                  component:NSNotFound
                                                canvasState:nil
                                                     editor:mockEditor
                                                   position:CGPointMake(100, 100)
                                              bindingsState:testEditor.bindingsState
                                               patchLibrary:testEditor.patchLibrary
                                         alreadyExistsBlock:nil
                                            newBindingBlock:nil];

  // Assert: Should return a valid result without crashing
  XCTAssertNotNil(result, @"Result should not be nil even with nil blocks");
  [mockEditor stopMocking];
}

- (void)test_addConnectionsToLayerPorts_WithEmptyArray_ReturnsSelf
{
  // Arrange
  DTComposition c = DTComposition(1000).child(
    DTScreen(2000).child(DTRectangle(3000).position(DTAbsolute(100, 100)).size(DTSize(100, 100))));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"Error creating test editor: %@", error.description);

  DEEditor *editor = testEditor.editor;
  [editor setFocus:[DEEditorFocus layerPatch:3000]];

  DEInsertionModel *im = [editor rootInsertionModel];

  // Mock the editor controller interface
  id mockEditor = OCMProtocolMock(@protocol(DEEditorControllerInterface));

  // Act: Call with empty array
  DEInsertionModel *result = [im addConnectionsToLayerPorts:@[]
                                                  component:NSNotFound
                                                canvasState:nil
                                                     editor:mockEditor
                                                   position:CGPointMake(100, 100)
                                              bindingsState:testEditor.bindingsState
                                               patchLibrary:testEditor.patchLibrary
                                         alreadyExistsBlock:nil
                                            newBindingBlock:nil];

  // Assert: With no ports to process, the result should be the same model
  XCTAssertNotNil(result, @"Result should not be nil");
  XCTAssertEqual(result.patch.patchGraph.connections.count,
                 im.patch.patchGraph.connections.count,
                 @"Connection count should be unchanged with empty port array");
  [mockEditor stopMocking];
}

@end
