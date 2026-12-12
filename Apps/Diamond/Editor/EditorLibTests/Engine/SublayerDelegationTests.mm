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

#import <EditorLib/DECanvasLayerModel.h>
#import <EditorLib/DEModelController.h>
#import <EditorTestInfra/DETestEditor.h>
#import <EditorTestInfra/DTComposition.h>
#import <LayerHierarchyLib/DEFlattenedLayerHierarchyModel.h>
#import <LayerHierarchyLib/DELayerListManipulationController.h>
#import <Model/DEComposition.h>
#import <Model/DEPortEditorData.h>
#import <Model/DEValue.h>
#import <Utils/NSArray+DAdditions.h>
#import <diamond/foundation/types.h>

using namespace diamond::engine;

@interface SublayerDelegationTests : XCTestCase
@end

@implementation SublayerDelegationTests

- (void)test_writeToComponentInstanceSublayerFromVirtualSublayer
{
  const DEIdentifier rect1ID = 1001;
  const DEIdentifier rect2ID = 1002;
  const DEIdentifier rect3ID = 1003;
  const Value initialVirtualInputValue = Value(DimensionVec2Make({100., 100.}));

  DTComposition c = DTComposition()
                      .mainComponent(DTBasicLayerComponent("MyComponent")
                                       .sublayerContainer(DTSublayerContainer().virtualInput(
                                         {
                                           .name = "virtualSize",
                                           .tag = DELayerPortTag::Size,
                                           .type = DEValueType::DIMENSION_VEC2,
                                         },
                                         initialVirtualInputValue)))
                      .child(DTLayerComponentInstance("MyComponent")
                               .child(DTRectangle(rect1ID).size(DTSize(10., 10.)))
                               .child(DTRectangle(rect2ID).size(DTSize(20., 20.)))
                               .child(DTRectangle(rect3ID).size(DTSize(30., 30.))));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);
  DEEditor *editor = testEditor.editor;
  // 2 frames for virtual sublayer changes to take effect
  [testEditor evaluateAndWaitEditorUpdate:self];
  [testEditor evaluateAndWaitEditorUpdate:self];

  // Delegate the size of the sublayers using simple layers.

  // Confirm component and virtual sublayer created
  DEComponent *component = [editor.modelController.composition componentByTestName:@"MyComponent"];
  XCTAssertNotNil(component, @"Couldn't find component");
  DEComponent *virtualSublayer =
    [editor.modelController.composition virtualSublayerMainForComponentPrototype:component.prototype];
  XCTAssertNotNil(virtualSublayer, @"Couldn't find virtualSublayer component");

  // Select the patches and layers.
  DECanvasLayerModel *rect1Layer = [testEditor canvasLayerModelForIdentifier:rect1ID];
  XCTAssertNotNil(rect1Layer, @"Couldn't find rect1Layer layer");
  DECanvasLayerModel *rect2Layer = [testEditor canvasLayerModelForIdentifier:rect2ID];
  XCTAssertNotNil(rect2Layer, @"Couldn't find rect2Layer layer");
  DECanvasLayerModel *rect3Layer = [testEditor canvasLayerModelForIdentifier:rect3ID];
  XCTAssertNotNil(rect3Layer, @"Couldn't find rect3Layer layer");

  // Check values match virtual sublayer port default
  {
    DEValue *expectedValue = [DEValue valueWithEngineValue:initialVirtualInputValue];
    DEValue *rect1SizeValue = [testEditor valueFromProperty:rect1Layer.sizeProperty];
    XCTAssertEqualObjects(rect1SizeValue, expectedValue, @"rect1Layer did not get size set");
    DEValue *rect2SizeValue = [testEditor valueFromProperty:rect2Layer.sizeProperty];
    XCTAssertEqualObjects(rect2SizeValue, expectedValue, @"rect2Layer did not get size set");
    DEValue *rect3SizeValue = [testEditor valueFromProperty:rect3Layer.sizeProperty];
    XCTAssertEqualObjects(rect3SizeValue, expectedValue, @"rect3Layer did not get size set");
  }

  // Update value on virtual sublayer port
  DEValue *updatedValue = [DEValue valueWithDimensionVec2:DimensionVec2Make({200., 200.})];
  {
    // Enter component to edit value
    [testEditor.editor editMainComponentAndPushOnStack:component observingInstance:DEIdentifierInvalid];
    [testEditor evaluateAndWaitEditorUpdate:self];

    DEPatchInstance *virtualSublayerInstance = component.findVirtualSublayer;
    const DEIdentifier virtualSizePortID = virtualSublayerInstance.inputs.firstObject.identifier;

    DEInsertionModel *im = editor.currentContainerInsertionModel;
    im = [im addValues:@{@(virtualSizePortID) : updatedValue}];
    XCTAssert([editor insertInsertionModel:im priorityRenderer:nil error:nil], @"Insertion model failed.");

    // 2 frames for virtual sublayer changes to take effect
    [testEditor.editor exitComponent];
    [testEditor evaluateAndWaitEditorUpdate:self];
    [testEditor evaluateAndWaitEditorUpdate:self];
  }

  // Check values match updated virtual sublayer port value
  {
    DEValue *expectedValue = updatedValue;
    DEValue *rect1SizeValue = [testEditor valueFromProperty:rect1Layer.sizeProperty];
    XCTAssertEqualObjects(rect1SizeValue, expectedValue, @"rect1Layer did not get size updated");
    DEValue *rect2SizeValue = [testEditor valueFromProperty:rect2Layer.sizeProperty];
    XCTAssertEqualObjects(rect2SizeValue, expectedValue, @"rect2Layer did not get size updated");
    DEValue *rect3SizeValue = [testEditor valueFromProperty:rect3Layer.sizeProperty];
    XCTAssertEqualObjects(rect3SizeValue, expectedValue, @"rect3Layer did not get size updated");
  }
}

- (void)test_readFromComponentInstanceSublayerFromVirtualSublayer
{
  const DEIdentifier myComponentID = 1000;
  const DEIdentifier componentWithOpacityInputID = 1001;
  const DEIdentifier componentWithOpacityOutputID = 1002;
  const DEIdentifier componentWithoutOpacityPortID = 1003;

  const DTPort opacityPort = {
    .name = "Opacity",
    .tag = DELayerPortTag::Opacity,
    .type = DEValueType::FLOAT,
  };

  const Value virtualOpacityDefaultValue = Value(0.1);
  const Value inputOpacityDefaultValue = Value(0.2);
  const Value outputOpacityDefaultValue = Value(0.3);

  // Build a composition with a component that reads opacity from virtual sublayers
  // and has child layers that each have different ways they will handle this.
  DTComposition c =
    DTComposition()
      .mainComponent(DTBasicLayerComponent("MyComponent")
                       .sublayerContainer(DTSublayerContainer().virtualOutput(opacityPort, virtualOpacityDefaultValue)))
      .mainComponent(
        DTBasicLayerComponent("ChildComponentWithOpacityInput").input(opacityPort, inputOpacityDefaultValue))
      .mainComponent(
        DTBasicLayerComponent("ChildComponentWithOpacityOutput").output(opacityPort, outputOpacityDefaultValue))
      .mainComponent(DTBasicLayerComponent("ChildComponentWithoutOpacityPort"))
      .child(DTLayerComponentInstance("MyComponent", myComponentID)
               .child(DTLayerComponentInstance("ChildComponentWithOpacityInput", componentWithOpacityInputID))
               .child(DTLayerComponentInstance("ChildComponentWithOpacityOutput", componentWithOpacityOutputID))
               .child(DTLayerComponentInstance("ChildComponentWithoutOpacityPort", componentWithoutOpacityPortID)));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);
  DEEditor *editor = testEditor.editor;

  // Enter main component
  DEPatchContainer *myComponent = [editor.modelController.composition componentByTestName:@"MyComponent"];
  [editor editMainComponentAndPushOnStack:myComponent observingInstance:myComponentID];
  [testEditor evaluateAndWaitEditorUpdate:self];

  // Find virtual sublayer instance
  const DEPatchInstance *const virtualSublayerInstance = myComponent.findVirtualSublayer;
  const DEIdentifier virtualOpacityPortID = virtualSublayerInstance.outputs.firstObject.identifier;

  // Observe the full loop out the output so we can read it.
  [testEditor.editor setVisibleLoopPorts:[NSSet setWithObjects:@(virtualOpacityPortID), nil]];
  [testEditor evaluateAndWaitEditorUpdate:self];

  // Check the loop values match up with the sublayers.
  NSArray<DEValue *> *virtualOpacityLoop = testEditor.modelController.fullLoopValues[@(virtualOpacityPortID)];
  XCTAssertEqual(virtualOpacityLoop.count, 3, @"Loop should have value for each sublayer.");
  XCTAssertEqual(
    virtualOpacityLoop[0].engineValue, inputOpacityDefaultValue, @"First value should be from input of component.");
  XCTAssertEqual(
    virtualOpacityLoop[1].engineValue, outputOpacityDefaultValue, @"Second value should be from output of component.");
  XCTAssertEqual(virtualOpacityLoop[2].engineValue,
                 virtualOpacityDefaultValue,
                 @"Third value should be from auto-prop on component.");
}

- (void)test_movingLayerUnderComponentWithVirtualSublayerAutoProp
{
  const DEIdentifier parentComponentID = 1000;
  const DEIdentifier childComponentID = 1001;
  const DEIdentifier groupID = 1002;

  // Build a composition with a component that reads opacity from virtual sublayers
  // and has another component that starts out not under that layer.
  DTComposition c = DTComposition()
                      .mainComponent(DTBasicLayerComponent("ParentComponent")
                                       .sublayerContainer(DTSublayerContainer().virtualOutput({
                                         .name = "Opacity",
                                         .tag = DELayerPortTag::Opacity,
                                         .type = DEValueType::FLOAT,
                                       })))
                      .mainComponent(DTBasicLayerComponent("ChildComponent"))
                      .child(DTLayerComponentInstance("ParentComponent", parentComponentID))
                      .child(DTGroup(groupID).child(DTLayerComponentInstance("ChildComponent", childComponentID)));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);
  DEEditor *editor = testEditor.editor;

  DELayerListManipulationController *manipulationController =
    [[DELayerListManipulationController alloc] initWithEditor:editor
                                            portValuesManager:editor.modelController.portValuesManager
                                            bindingDataSource:editor.modelController.bindingDataSource];
  manipulationController.rendererInspector = testEditor.rendererInspector;

  // Helper to move layer to a new parent.
  void (^moveLayer)(DEIdentifier, DEIdentifier) = ^(DEIdentifier layerID, DEIdentifier newParentID) {
    DERoot *currentRoot = editor.modelController.composition.root;

    DEFlattenedLayerHierarchyModel *flattenedHierarchy = [[DEFlattenedLayerHierarchyModel alloc]
      initWithLayerHierarchyModel:currentRoot.layerHierarchy
                       patchGraph:currentRoot.patchGraph
                     lockedLayers:currentRoot.editorData.lockedLayers ?: [NSSet set]
                       mainLookup:editor.modelController.mainLookup];

    [manipulationController moveLayers:@[ @(layerID) ]
                         toParentLayer:@(newParentID)
                               atIndex:0
                    flattenedHierarchy:flattenedHierarchy];
    [testEditor evaluateAndWaitEditorUpdate:self];
  };

  // Confirm it initially does not have the opacity auto-prop.
  {
    DEPatchInstance *childComponentInstance =
      [editor.modelController.composition.root findPatchWithIdentifier:childComponentID];
    DEPortModel *opacityPort = [childComponentInstance.inputs
      de_firstObjectPassingTest:^BOOL(DEPortModel *_Nonnull port, NSUInteger idx, BOOL *stop) {
        return port.tag == DELayerPortTag::Opacity;
      }];
    XCTAssertNil(opacityPort, @"Should not have an opacity port at all.");
  }

  // Move under layer and confirm it now does have the opacity auto-prop.
  moveLayer(childComponentID, parentComponentID);
  {
    DEPatchInstance *childComponentInstance =
      [editor.modelController.composition.root findPatchWithIdentifier:childComponentID];
    DEPortModel *opacityPort = [childComponentInstance.inputs
      de_firstObjectPassingTest:^BOOL(DEPortModel *_Nonnull port, NSUInteger idx, BOOL *stop) {
        return port.tag == DELayerPortTag::Opacity;
      }];
    XCTAssertNotNil(opacityPort, @"Should have an opacity port.");
    XCTAssertTrue(opacityPort.editorData.virtualSublayerAutoProp, @"Opacity port should be marked as an auto-prop.");
  }

  // Move out layer and confirm it again does not have the opacity auto-prop.
  moveLayer(childComponentID, groupID);
  {
    DEPatchInstance *childComponentInstance =
      [editor.modelController.composition.root findPatchWithIdentifier:childComponentID];
    DEPortModel *opacityPort = [childComponentInstance.inputs
      de_firstObjectPassingTest:^BOOL(DEPortModel *_Nonnull port, NSUInteger idx, BOOL *stop) {
        return port.tag == DELayerPortTag::Opacity;
      }];
    XCTAssertNil(opacityPort, @"Should not have an opacity port at all.");
  }
}

@end
