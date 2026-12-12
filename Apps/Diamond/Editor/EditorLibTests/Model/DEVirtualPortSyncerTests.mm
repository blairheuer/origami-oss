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

#import <ComponentInfoLib/DEEditableComponentWrapper.h>
#import <EditorLib/DECanvasLayerModel.h>
#import <EditorLib/DEPatchContainer+ComponentMutations.h>
#import <EditorModel/DEInsertionModel.h>
#import <EditorTestInfra/DETestEditor.h>
#import <EditorTestInfra/DTComposition.h>
#import <Model/DEComposition.h>
#import <Model/DELayer.h>
#import <Model/DELayerHierarchy.h>
#import <Model/DEPatchModel+Mutations.h>
#import <Model/DEPortModel.h>
#import <Model/DEPortModel+Mutations.h>
#import <Utils/NSArray+DAdditions.h>
#import <diamond/foundation/types.h>

@interface DEVirtualPortSyncerTests : XCTestCase
@end

@implementation DEVirtualPortSyncerTests

// Helper to get port with tag from a patch
static DEPortModel *findPortWithTag(__kindof DEPatchModel *patch, const DELayerPortTag tag)
{
  return [patch.inputs de_firstObjectPassingTest:^BOOL(DEPortModel *_Nonnull port, NSUInteger idx, BOOL *stop) {
    return port.tag == tag;
  }];
}

// Helper to get the size port from a patch
static DEPortModel *findSizePort(__kindof DEPatchModel *patch)
{
  return findPortWithTag(patch, DELayerPortTag::Size);
}

- (void)test_virtualPortUpdated_syncComposition
{
  const DEIdentifier rectInRootUnderComponentID = 1001;
  const DEIdentifier rectInRootOutsideComponentID = 1002;
  const DEIdentifier rectInComponentUnderComponentID = 1003;
  const DEIdentifier rectInComponentOutsideComponentID = 1004;

  // Composition with two components with virtual sublayers, one inside the other.
  DTComposition c =
    DTComposition()
      .mainComponent(DTBasicLayerComponent("MyComponentB")
                       .sublayerContainer(DTSublayerContainer().virtualInput({
                         .name = "virtualSize",
                         .tag = DELayerPortTag::Size,
                         .type = DEValueType::DIMENSION_VEC2,
                       })))
      .mainComponent(
        DTBasicLayerComponent("MyComponentA")
          .sublayerContainer(DTSublayerContainer().virtualInput({
            .name = "virtualSize",
            .tag = DELayerPortTag::Size,
            .type = DEValueType::DIMENSION_VEC2,
          }))
          .child(DTLayerComponentInstance("MyComponentB").child(DTRectangle(rectInComponentUnderComponentID)))
          .child(DTRectangle(rectInComponentOutsideComponentID)))
      .child(DTLayerComponentInstance("MyComponentA").child(DTRectangle(rectInRootUnderComponentID)))
      .child(DTRectangle(rectInRootOutsideComponentID));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);
  DEEditor *editor = testEditor.editor;

  // Confirm component A and virtual sublayer created
  DEComponent *componentA = [editor.modelController.composition componentByTestName:@"MyComponentA"];
  XCTAssertNotNil(componentA, @"Couldn't find MyComponentA");
  DEComponent *virtualSublayerA =
    [editor.modelController.composition virtualSublayerMainForComponentPrototype:componentA.prototype];
  XCTAssertNotNil(virtualSublayerA, @"Couldn't find virtualSublayer component for MyComponentA");
  DEPortModel *virtualSublayerSizePortA = findSizePort(virtualSublayerA);
  XCTAssertNotNil(virtualSublayerSizePortA, @"Couldn't find size port on virtualSublayer component for MyComponentA.");

  // Confirm component B and virtual sublayer created
  DEComponent *componentB = [editor.modelController.composition componentByTestName:@"MyComponentB"];
  XCTAssertNotNil(componentB, @"Couldn't find MyComponentB");
  DEComponent *virtualSublayerB =
    [editor.modelController.composition virtualSublayerMainForComponentPrototype:componentB.prototype];
  XCTAssertNotNil(virtualSublayerB, @"Couldn't find virtualSublayer component for MyComponentB");
  DEPortModel *virtualSublayerSizePortB = findSizePort(virtualSublayerB);
  XCTAssertNotNil(virtualSublayerSizePortB, @"Couldn't find size port on virtualSublayer component for MyComponentB.");

  // Check rectangles in root, one should have virtualPortID set (under component) and the other should not.
  // Confirm that Rectangle size port does NOT have virtualPortID set.
  {
    DECanvasLayerModel *rectLayer = [testEditor canvasLayerModelForIdentifier:rectInRootOutsideComponentID];
    DEPortModel *sizePort = findSizePort(rectLayer.patch);
    XCTAssertEqual(sizePort.virtualPortID,
                   DEIdentifierInvalid,
                   @"Rectangle in root outside component size port should NOT have virtualPortID set.");
  }
  {
    DECanvasLayerModel *rectLayer = [testEditor canvasLayerModelForIdentifier:rectInRootUnderComponentID];
    DEPortModel *sizePort = findSizePort(rectLayer.patch);
    XCTAssertEqual(sizePort.virtualPortID,
                   virtualSublayerSizePortA.identifier,
                   @"Rectangle in root under component size port SHOULD have virtualPortID set.");
  }

  // Enter instance of MyComponentA and confirm rectangles inside component are similarly correct.
  // Enter component to edit value
  [testEditor.editor editMainComponentAndPushOnStack:componentA observingInstance:DEIdentifierInvalid];
  [testEditor evaluateAndWaitEditorUpdate:self];
  {
    DECanvasLayerModel *rectLayer = [testEditor canvasLayerModelForIdentifier:rectInComponentOutsideComponentID];
    DEPortModel *sizePort = findSizePort(rectLayer.patch);
    XCTAssertEqual(sizePort.virtualPortID,
                   DEIdentifierInvalid,
                   @"Rectangle in component outside component size port should NOT have virtualPortID set.");
  }
  {
    DECanvasLayerModel *rectLayer = [testEditor canvasLayerModelForIdentifier:rectInComponentUnderComponentID];
    DEPortModel *sizePort = findSizePort(rectLayer.patch);
    XCTAssertEqual(sizePort.virtualPortID,
                   virtualSublayerSizePortB.identifier,
                   @"Rectangle in component under component size port SHOULD have virtualPortID set.");
  }
}

- (void)test_virtualPortUpdated_whenLayersMoved
{
  const DEIdentifier componentID = 1001;
  const DEIdentifier rectID = 2001;

  // Start with composition with Rectangle not under component.
  DTComposition c = DTComposition()
                      .mainComponent(DTBasicLayerComponent("MyComponent")
                                       .sublayerContainer(DTSublayerContainer().virtualInput({
                                         .name = "virtualSize",
                                         .tag = DELayerPortTag::Size,
                                         .type = DEValueType::DIMENSION_VEC2,
                                       })))
                      .child(DTLayerComponentInstance("MyComponent", componentID))
                      .child(DTRectangle(rectID));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);
  DEEditor *editor = testEditor.editor;

  // Confirm component and virtual sublayer created
  DEComponent *component = [editor.modelController.composition componentByTestName:@"MyComponent"];
  XCTAssertNotNil(component, @"Couldn't find component.");
  DEComponent *virtualSublayer =
    [editor.modelController.composition virtualSublayerMainForComponentPrototype:component.prototype];
  XCTAssertNotNil(virtualSublayer, @"Couldn't find virtualSublayer component.");
  DEPortModel *virtualSublayerSizePort = findSizePort(virtualSublayer);
  XCTAssertNotNil(virtualSublayerSizePort, @"Couldn't find size port on virtualSublayer component.");

  // Confirm that Rectangle size port does NOT have virtualPortID set.
  {
    DECanvasLayerModel *rectLayer = [testEditor canvasLayerModelForIdentifier:rectID];
    DEPortModel *sizePort = findSizePort(rectLayer.patch);
    XCTAssertEqual(
      sizePort.virtualPortID, DEIdentifierInvalid, @"Rectangle size port should not have virtualPortID set.");
  }

  // Move rectangle under component
  {
    DEInsertionModel *im = [testEditor.editor rootInsertionModel];
    DELayerHierarchy *updatedLayerHierarchy = [im.patch.layerHierarchy layerHierarchyByTransferringSublayer:rectID
                                                                                                         to:componentID
                                                                                                    atIndex:0];
    im = [im insertionModelWithPatch:[im.patch modelByUpdatingLayerHierarchy:updatedLayerHierarchy]];
    XCTAssert([editor insertInsertionModel:im priorityRenderer:nil error:nil], @"Insertion model failed.");
  }

  // Confirm that Rectangle size port DOES not have virtualPortID set.
  {
    DECanvasLayerModel *rectLayer = [testEditor canvasLayerModelForIdentifier:rectID];
    DEPortModel *sizePort = findSizePort(rectLayer.patch);
    XCTAssertEqual(sizePort.virtualPortID,
                   virtualSublayerSizePort.identifier,
                   @"Rectangle size port should have virtualPortID set.");
  }

  // Move rectangle back out from under component
  {
    DEInsertionModel *im = [testEditor.editor rootInsertionModel];
    DELayerHierarchy *updatedLayerHierarchy =
      [im.patch.layerHierarchy layerHierarchyByTransferringSublayer:rectID
                                                                 to:im.patch.layerHierarchy.root.identifier
                                                            atIndex:0];
    im = [im insertionModelWithPatch:[im.patch modelByUpdatingLayerHierarchy:updatedLayerHierarchy]];
    XCTAssert([editor insertInsertionModel:im priorityRenderer:nil error:nil], @"Insertion model failed.");
  }

  // Confirm that Rectangle size port does NOT have virtualPortID set.
  {
    DECanvasLayerModel *rectLayer = [testEditor canvasLayerModelForIdentifier:rectID];
    DEPortModel *sizePort = findSizePort(rectLayer.patch);
    XCTAssertEqual(
      sizePort.virtualPortID, DEIdentifierInvalid, @"Rectangle size port should not have virtualPortID set.");
  }
}

- (void)test_virtualPortUpdated_whenVirtualSublayerInputsChange
{
  const DEIdentifier componentID = 1001;
  const DEIdentifier rectID = 2001;
  const DEIdentifier virtualSizePortID = 3001;

  // Start without virtual port on virtual sublayer.
  DTComposition c = DTComposition()
                      .mainComponent(DTBasicLayerComponent("MyComponent").sublayerContainer())
                      .child(DTLayerComponentInstance("MyComponent", componentID).child(DTRectangle(rectID)));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);
  DEEditor *editor = testEditor.editor;

  // Confirm component and virtual sublayer created
  DEComponent *component = [editor.modelController.composition componentByTestName:@"MyComponent"];
  XCTAssertNotNil(component, @"Couldn't find component.");
  DEComponent *virtualSublayer =
    [editor.modelController.composition virtualSublayerMainForComponentPrototype:component.prototype];
  XCTAssertNotNil(virtualSublayer, @"Couldn't find virtualSublayer component.");
  DEPortModel *virtualSublayerSizePort = findSizePort(virtualSublayer);
  XCTAssertNil(virtualSublayerSizePort, @"Virtual sublayer should start without size port.");

  // Confirm that Rectangle size port does NOT have virtualPortID set.
  {
    DECanvasLayerModel *rectLayer = [testEditor canvasLayerModelForIdentifier:rectID];
    DEPortModel *sizePort = findSizePort(rectLayer.patch);
    XCTAssertEqual(
      sizePort.virtualPortID, DEIdentifierInvalid, @"Rectangle size port should not have virtualPortID set.");
  }

  // Add size port to virtual sublayer
  {
    // Just copy the size port from the rectangle and change name and identifier for simplicity.
    DECanvasLayerModel *rectLayer = [testEditor canvasLayerModelForIdentifier:rectID];
    DEPortModel *virtualSizePort = findSizePort(rectLayer.patch);
    virtualSizePort = [virtualSizePort modelWithName:@"virtualSize"];
    virtualSizePort = [virtualSizePort modelWithIdentifier:virtualSizePortID];

    DEComponent *updatedVirtualSublayer = [virtualSublayer modelByAddingComponentPort:virtualSizePort
                                                                           atPosition:CGPointZero
                                                                              isInput:YES
                                                               componentPublishedPort:nil
                                                               publishedSplitterPatch:nil];
    DEInsertionModel *im = [DEInsertionModel modelWithPatch:updatedVirtualSublayer];
    XCTAssert([editor insertInsertionModel:im priorityRenderer:nil error:nil], @"Insertion model failed.");
  }

  // Confirm that size port was added to virtual sublayer
  virtualSublayer = [editor.modelController.composition virtualSublayerMainForComponentPrototype:component.prototype];
  XCTAssertNotNil(virtualSublayer, @"Couldn't find virtualSublayer component.");
  virtualSublayerSizePort = findSizePort(virtualSublayer);
  XCTAssertNotNil(virtualSublayerSizePort, @"Virtual sublayer should have size port.");

  // Confirm that Rectangle size port DOES not have virtualPortID set.
  {
    DECanvasLayerModel *rectLayer = [testEditor canvasLayerModelForIdentifier:rectID];
    DEPortModel *sizePort = findSizePort(rectLayer.patch);
    XCTAssertEqual(sizePort.virtualPortID,
                   virtualSublayerSizePort.identifier,
                   @"Rectangle size port should have virtualPortID set.");
  }

  // Remove size port to virtual sublayer
  {
    DEEditableComponentWrapper *editableVirtualSublayer =
      [[DEEditableComponentWrapper alloc] initWithWithComponent:virtualSublayer customInsertionModel:nil];
    editableVirtualSublayer = [editableVirtualSublayer modelByDeletingPortAndPublishedPatch:virtualSublayerSizePort];
    DEInsertionModel *im = [editableVirtualSublayer insertionModelFromCurrentComponent];
    XCTAssert([editor insertInsertionModel:im priorityRenderer:nil error:nil], @"Insertion model failed.");
  }

  // Confirm that size port was removed from virtual sublayer
  virtualSublayer = [editor.modelController.composition virtualSublayerMainForComponentPrototype:component.prototype];
  XCTAssertNotNil(virtualSublayer, @"Couldn't find virtualSublayer component.");
  virtualSublayerSizePort = findSizePort(virtualSublayer);
  XCTAssertNil(virtualSublayerSizePort, @"Virtual sublayer should not have size port.");

  // Confirm that Rectangle size port does NOT have virtualPortID set.
  {
    DECanvasLayerModel *rectLayer = [testEditor canvasLayerModelForIdentifier:rectID];
    DEPortModel *sizePort = findSizePort(rectLayer.patch);
    XCTAssertEqual(
      sizePort.virtualPortID, DEIdentifierInvalid, @"Rectangle size port should not have virtualPortID set.");
  }
}

- (void)test_virtualPortKept_whenSublayerInputsChange
{
  const DEIdentifier componentAID = 1001;
  const DEIdentifier componentBID = 2001;
  const DEIdentifier rectID = 3001;

  DTComposition c = DTComposition()
                      .mainComponent(DTBasicLayerComponent("MyComponentA")
                                       .sublayerContainer(DTSublayerContainer().virtualInput({
                                         .name = "virtualSize",
                                         .tag = DELayerPortTag::Size,
                                         .type = DEValueType::DIMENSION_VEC2,
                                       })))
                      .mainComponent(DTBasicLayerComponent("MyComponentB")
                                       .input({
                                         .name = "Size",
                                         .tag = DELayerPortTag::Size,
                                         .type = DEValueType::DIMENSION_VEC2,
                                       }))
                      .child(DTLayerComponentInstance("MyComponentA", componentAID)
                               .child(DTLayerComponentInstance("MyComponentB", componentBID))
                               .child(DTRectangle(rectID)));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);
  DEEditor *editor = testEditor.editor;

  // Confirm component A and virtual sublayer created
  DEComponent *componentA = [editor.modelController.composition componentByTestName:@"MyComponentA"];
  XCTAssertNotNil(componentA, @"Couldn't find MyComponentA");
  DEComponent *virtualSublayerA =
    [editor.modelController.composition virtualSublayerMainForComponentPrototype:componentA.prototype];
  XCTAssertNotNil(virtualSublayerA, @"Couldn't find virtualSublayer component for MyComponentA");
  DEPortModel *virtualSublayerSizePortA = findSizePort(virtualSublayerA);
  XCTAssertNotNil(virtualSublayerSizePortA, @"Couldn't find size port on virtualSublayer component for MyComponentA.");

  // Confirm component B and virtual sublayer created
  DEComponent *componentB = [editor.modelController.composition componentByTestName:@"MyComponentB"];
  XCTAssertNotNil(componentB, @"Couldn't find MyComponentB");
  DEPortModel *sizePortB = findSizePort(componentB);
  XCTAssertNotNil(sizePortB, @"Couldn't find size port on component MyComponentB.");

  // Check that instance of MyComponentB has size port marked.
  {
    DECanvasLayerModel *myComponentBLayer = [testEditor canvasLayerModelForIdentifier:componentBID];
    DEPortModel *sizePort = findSizePort(myComponentBLayer.patch);
    XCTAssertEqual(sizePort.virtualPortID,
                   virtualSublayerSizePortA.identifier,
                   @"MyComponentB in root under component size port SHOULD have virtualPortID set.");
  }

  // Add another port to MyComponentB
  {
    // Just copy the position port from the rectangle.
    DECanvasLayerModel *rectLayer = [testEditor canvasLayerModelForIdentifier:rectID];
    DEPortModel *positionPort = findPortWithTag(rectLayer.patch, DELayerPortTag::Position);

    DEComponent *updatedComponentB = [componentB modelByAddingComponentPort:positionPort
                                                                 atPosition:CGPointZero
                                                                    isInput:YES
                                                     componentPublishedPort:nil
                                                     publishedSplitterPatch:nil];
    DEInsertionModel *im = [DEInsertionModel modelWithPatch:updatedComponentB];
    XCTAssert([editor insertInsertionModel:im priorityRenderer:nil error:nil], @"Insertion model failed.");
  }

  // Check that instance of MyComponentB has still size port marked.
  {
    DECanvasLayerModel *myComponentBLayer = [testEditor canvasLayerModelForIdentifier:componentBID];
    DEPortModel *sizePort = findSizePort(myComponentBLayer.patch);
    XCTAssertEqual(sizePort.virtualPortID,
                   virtualSublayerSizePortA.identifier,
                   @"MyComponentB in root under component size port SHOULD still have virtualPortID set.");
    DEPortModel *positionPort = findPortWithTag(myComponentBLayer.patch, DELayerPortTag::Position);
    XCTAssertNotNil(positionPort, @"MyComponentB should in root should also have had position port added.");
  }
}

@end
