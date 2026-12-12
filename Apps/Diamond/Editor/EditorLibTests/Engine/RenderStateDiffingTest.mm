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
#import <EditorLib/DECanvasProperty.h>
#import <EditorLib/DECanvasPropertyValues.h>
#import <EditorLib/DEModelController.h>
#import <EditorTestInfra/DETestEditor.h>
#import <EditorTestInfra/DTComposition.h>
#import <folly/MapUtil.h>

using namespace diamond::engine;

@interface RenderDiffingTests : XCTestCase
@end

@implementation RenderDiffingTests

- (void)testChangedLayers
{
  const DEIdentifier componentID = DEIdentifierCreate();
  const DEIdentifier rectangleID = DEIdentifierCreate();

  DTComposition c =
    DTComposition()
      .mainComponent(DTBasicLayerComponent("MyComponent")
                       .size(DTSize(100., 100.))
                       .sublayer(DTRectangle().position(DTAbsolute(0., 0.))))
      .child(DTScreen()
               .child(DTLayerComponentInstance("MyComponent", componentID).position(DTAbsolute(50., 50.)))
               .child(DTGroup().child(DTGroup()
                                        .child(DTRectangle().position(DTAbsolute(100., 100.)))
                                        .child(DTRectangle(rectangleID).position(DTAbsolute(150., 150.)))
                                        .child(DTRectangle().position(DTAbsolute(200., 200.))))));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);

  // Get the starting RenderState from engineBridge
  RenderState renderState = [testEditor getRenderState];

  DECanvasLayerModel *componentLayer = [testEditor canvasLayerModelForIdentifier:componentID];
  XCTAssertNotNil(componentLayer, @"Couldn't find layer");
  DECanvasLayerModel *rectLayer = [testEditor canvasLayerModelForIdentifier:rectangleID];
  XCTAssertNotNil(rectLayer, @"Couldn't find layer");

  DECanvasProperty *positionProperty = componentLayer.positionProperty;
  XCTAssertNotNil(positionProperty, @"Couldn't find position on component");

  DECanvasProperty *sizeProperty = rectLayer.sizeProperty;
  XCTAssertNotNil(sizeProperty, @"Couldn't find size on rectangle");

  // Change position and size on two different layers
  const diamond::engine::FloatVec3 newPosition = {.x = 0., .y = 0., .z = 0.};
  [testEditor.modelController.portValuesManager writeValue:[DEValue valueWithFloatVec3:DEFloatVec3 {0., 0.}]
                                                   forPort:positionProperty.layerPort.identifier];

  const diamond::engine::FloatVec2 newSize = {.x = 103., .y = 120.};
  [testEditor.modelController.portValuesManager
    writeValue:[DEValue valueWithDimensionVec2:diamond::engine::DimensionVec2Make(newSize)]
       forPort:sizeProperty.layerPort.identifier];

  // Make sure to step the renderer.
  [testEditor evaluateAndWaitEditorUpdate:self];

  // Get a new RenderState from engineBridge
  RenderState newRenderState = [testEditor getRenderState];

  // Compute the difference
  const auto diff = renderState.diff(newRenderState);

  XCTAssertEqual(diff.changedLayers.size(), 2, @"There has to be two changed layers");
  XCTAssertEqual(diff.addedLayers.size(), 0, @"There are no added layers in this diff");
  XCTAssertEqual(diff.addedHierarchies.size(), 0, @"There are no added hierarchies in this diff");
  XCTAssertEqual(diff.removedTopLevelLayers.size(), 0, @"There are no removed layers in this diff");

  PatchIndexPath rectIndexPath = PatchIndexPath(rectangleID, 0);
  PatchIndexPath componentIndexPath = PatchIndexPath(componentID, 0);

  const auto rectangle = folly::get_default(diff.changedLayers, rectIndexPath, {});
  XCTAssertEqual(rectangle.size, newSize);

  const auto component = folly::get_default(diff.changedLayers, componentIndexPath, {});
  XCTAssertEqual(component.position, newPosition);
}

- (void)testNoChanges
{
  const DEIdentifier componentID = DEIdentifierCreate();
  const DEIdentifier rectangleID = DEIdentifierCreate();

  DTComposition c =
    DTComposition()
      .mainComponent(DTBasicLayerComponent("MyComponent")
                       .size(DTSize(100., 100.))
                       .sublayer(DTRectangle().position(DTAbsolute(0., 0.))))
      .child(DTScreen()
               .child(DTLayerComponentInstance("MyComponent", componentID).position(DTAbsolute(50., 50.)))
               .child(DTGroup().child(DTGroup()
                                        .child(DTRectangle().position(DTAbsolute(100., 100.)))
                                        .child(DTRectangle(rectangleID).position(DTAbsolute(150., 150.)))
                                        .child(DTRectangle().position(DTAbsolute(200., 200.))))));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);

  // Get the starting RenderState from engineBridge
  RenderState renderState = [testEditor getRenderState];

  // step the renderer again.
  [testEditor evaluateAndWaitEditorUpdate:self];

  // Get a new RenderState from engineBridge
  RenderState newRenderState = [testEditor getRenderState];

  // Compute the difference
  const auto diff = renderState.diff(newRenderState);

  XCTAssertEqual(diff.changedLayers.size(), 0, @"There are no changed layers");
  XCTAssertEqual(diff.addedLayers.size(), 0, @"There are no added layers in this diff");
  XCTAssertEqual(diff.addedHierarchies.size(), 0, @"There are no added hierarchies in this diff");
  XCTAssertEqual(diff.removedTopLevelLayers.size(), 0, @"There are no removed layers in this diff");
}

- (void)testAddedLayers
{
  const DEIdentifier groupID = DEIdentifierCreate();
  const DEIdentifier rectangleID = DEIdentifierCreate();

  DTComposition c =
    DTComposition()
      .mainComponent(DTBasicLayerComponent("MyComponent")
                       .size(DTSize(100., 100.))
                       .sublayer(DTRectangle().position(DTAbsolute(0., 0.))))
      .child(DTScreen()
               .child(DTLayerComponentInstance("MyComponent").position(DTAbsolute(50., 50.)))
               .child(DTGroup().child(DTGroup(groupID)
                                        .input("Enable", false)
                                        .child(DTRectangle().position(DTAbsolute(100., 100.)))
                                        .child(DTRectangle(rectangleID).position(DTAbsolute(150., 150.)))
                                        .child(DTRectangle().position(DTAbsolute(200., 200.))))));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);

  // Get the starting RenderState from engineBridge
  RenderState renderState = [testEditor getRenderState];

  DECanvasLayerModel *groupLayer = [testEditor canvasLayerModelForIdentifier:groupID];
  XCTAssertNotNil(groupLayer, @"Couldn't find layer");

  DECanvasProperty *enableProperty = groupLayer.enabledProperty;
  XCTAssertNotNil(enableProperty, @"Couldn't find enable on group");

  // Enable the group
  [testEditor.modelController.portValuesManager writeValue:[DEValue valueWithBool:true]
                                                   forPort:enableProperty.layerPort.identifier];

  // Make sure to step the renderer.
  [testEditor evaluateAndWaitEditorUpdate:self];

  // Get a new RenderState from engineBridge
  RenderState newRenderState = [testEditor getRenderState];

  // Compute the difference
  const auto diff = renderState.diff(newRenderState);

  XCTAssertEqual(diff.changedLayers.size(), 0, @"There are no layers changed");
  XCTAssertEqual(diff.addedLayers.size(), 4, @"There are 4 new layers in this diff");
  XCTAssertEqual(diff.addedHierarchies.size(), 1, @"One hierarchy was added in this diff");
  XCTAssertEqual(diff.removedTopLevelLayers.size(), 0, @"There are no removed layers in this diff");

  PatchIndexPath groupIndexPath = PatchIndexPath(groupID, 0);
  auto addedHierarchy = diff.addedHierarchies.front();
  XCTAssertEqual(addedHierarchy.subHierarchy.layerPath, groupIndexPath);
  XCTAssertEqual(addedHierarchy.index, 0);
  XCTAssertFalse(addedHierarchy.mask);

  // On the added layers, check the existence of one of the rects.
  PatchIndexPath rectIndexPath = PatchIndexPath(rectangleID, 0);
  const auto rectangle = folly::get_default(diff.addedLayers, rectIndexPath, {});
  const auto pos = diamond::engine::FloatVec3 {150., 150., 0.};
  XCTAssertEqual(rectangle.position, pos);
}

- (void)testRemovedLayers
{
  const DEIdentifier groupID = DEIdentifierCreate();
  const DEIdentifier rectangleID = DEIdentifierCreate();

  DTComposition c =
    DTComposition()
      .mainComponent(DTBasicLayerComponent("MyComponent")
                       .size(DTSize(100., 100.))
                       .sublayer(DTRectangle().position(DTAbsolute(0., 0.))))
      .child(DTScreen()
               .child(DTLayerComponentInstance("MyComponent").position(DTAbsolute(50., 50.)))
               .child(DTGroup().child(DTGroup(groupID)
                                        .child(DTRectangle().position(DTAbsolute(100., 100.)))
                                        .child(DTRectangle(rectangleID).position(DTAbsolute(150., 150.)))
                                        .child(DTRectangle().position(DTAbsolute(200., 200.))))));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);

  // Get the starting RenderState from engineBridge
  RenderState renderState = [testEditor getRenderState];

  DECanvasLayerModel *groupLayer = [testEditor canvasLayerModelForIdentifier:groupID];
  XCTAssertNotNil(groupLayer, @"Couldn't find layer");

  DECanvasProperty *enableProperty = groupLayer.enabledProperty;
  XCTAssertNotNil(enableProperty, @"Couldn't find enable on group");

  // Disable the group
  [testEditor.modelController.portValuesManager writeValue:[DEValue valueWithBool:false]
                                                   forPort:enableProperty.layerPort.identifier];

  // Make sure to step the renderer.
  [testEditor evaluateAndWaitEditorUpdate:self];

  // Get a new RenderState from engineBridge
  RenderState newRenderState = [testEditor getRenderState];

  // New Render state must have 4 fewer layers.
  XCTAssertEqual(renderState.totalLayerCount() - newRenderState.totalLayerCount(), 4);

  // Compute the difference
  const auto diff = renderState.diff(newRenderState);

  XCTAssertEqual(diff.changedLayers.size(), 0, @"There are no layers changed");
  XCTAssertEqual(diff.addedLayers.size(), 0, @"There are no new layers in this diff");
  XCTAssertEqual(diff.addedHierarchies.size(), 0, @"There are no added hierarchies in this diff");
  XCTAssertEqual(diff.removedTopLevelLayers.size(), 1, @"There's one removed layer in this diff");

  PatchIndexPath groupIndexPath = PatchIndexPath(groupID, 0);
  auto removedLayerIndexPath = diff.removedTopLevelLayers.front();
  XCTAssertEqual(removedLayerIndexPath, groupIndexPath);
}

- (void)testMergeDiff
{
  const DEIdentifier enableLayerID = 1001001;
  const DEIdentifier changedLayerID = 2002002;
  const DEIdentifier disableLayerID = 3003003;

  DTComposition c =
    DTComposition()
      .mainComponent(DTBasicLayerComponent("MyComponent")
                       .size(DTSize(100., 100.))
                       .sublayer(DTRectangle().position(DTAbsolute(0., 0.))))
      .child(DTScreen()
               .child(DTLayerComponentInstance("MyComponent", changedLayerID).position(DTAbsolute(50., 50.)))
               .child(DTGroup().child(DTGroup(disableLayerID)
                                        .input("Enable", false)
                                        .child(DTRectangle().position(DTAbsolute(100., 100.)))
                                        .child(DTRectangle().position(DTAbsolute(150., 150.)))
                                        .child(DTRectangle().position(DTAbsolute(200., 200.)))))
               .child(DTGroup(enableLayerID).child(DTGroup().child(DTGroup()))));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);

  // Get the starting RenderState from engineBridge
  RenderState renderState = [testEditor getRenderState];

  DECanvasLayerModel *enabledLayer = [testEditor canvasLayerModelForIdentifier:enableLayerID];
  XCTAssertNotNil(enabledLayer, @"Couldn't find layer");

  DECanvasProperty *enableProperty = enabledLayer.enabledProperty;
  XCTAssertNotNil(enableProperty, @"Couldn't find enable on group");

  DECanvasLayerModel *disabledLayer = [testEditor canvasLayerModelForIdentifier:disableLayerID];
  XCTAssertNotNil(disabledLayer, @"Couldn't find layer");

  DECanvasProperty *disableProperty = disabledLayer.enabledProperty;
  XCTAssertNotNil(disableProperty, @"Couldn't find enable on group");

  DECanvasLayerModel *changedLayer = [testEditor canvasLayerModelForIdentifier:changedLayerID];
  XCTAssertNotNil(changedLayer, @"Couldn't find layer");

  DECanvasProperty *positionProperty = changedLayer.positionProperty;
  XCTAssertNotNil(positionProperty, @"Couldn't find position on component");

  // Enable the disabled group
  [testEditor.modelController.portValuesManager writeValue:[DEValue valueWithBool:true]
                                                   forPort:disableProperty.layerPort.identifier];

  // Disable the enabled group
  [testEditor.modelController.portValuesManager writeValue:[DEValue valueWithBool:false]
                                                   forPort:enableProperty.layerPort.identifier];

  // Update position on a layer
  [testEditor.modelController.portValuesManager writeValue:[DEValue valueWithFloatVec3:DEFloatVec3 {0., 0., 0.}]
                                                   forPort:positionProperty.layerPort.identifier];

  // Make sure to step the renderer.
  [testEditor evaluateAndWaitEditorUpdate:self];

  // Get a new RenderState from engineBridge
  RenderState newRenderState = [testEditor getRenderState];

  XCTAssertEqual(renderState.totalLayerCount(), 9); // Old render state must have 9 layers
  XCTAssertEqual(newRenderState.totalLayerCount(), 10); // New render state must have 10 layers

  // Compute the difference
  const auto diff = renderState.diff(newRenderState);

  XCTAssertEqual(diff.changedLayers.size(), 1, "There's one changed Layer");
  XCTAssertEqual(diff.addedLayers.size(), 4, @"There are 4 new layers in this diff");
  XCTAssertEqual(diff.addedHierarchies.size(), 1, @"One hierarchy was added in this diff");
  XCTAssertEqual(diff.removedTopLevelLayers.size(), 1, @"There's one removed layer in this diff");

  // Now merge the difference with the old diff
  renderState.mergeWithDiff(diff);

  XCTAssertEqual(renderState.totalLayerCount(), 10); // After the merge render state must have now 10 layers

  // Get a new diff from renderStates
  const auto newDiff = renderState.diff(newRenderState);

  // There must be 0 differences
  XCTAssertEqual(newDiff.changedLayers.size(), 0);
  XCTAssertEqual(newDiff.addedLayers.size(), 0);
  XCTAssertEqual(newDiff.addedHierarchies.size(), 0);
  XCTAssertEqual(newDiff.removedTopLevelLayers.size(), 0);
}

@end
