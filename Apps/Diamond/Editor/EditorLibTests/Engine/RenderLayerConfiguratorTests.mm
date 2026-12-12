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
#import <EditorTestInfra/DTComposition.h>
#import <Engine/renderer/render_layer_configurator.h>
#import <EngineBridge/DEEngineBridge.h>

using namespace diamond::engine;

@interface RenderLayerConfiguratorTests : XCTestCase
@end

@implementation RenderLayerConfiguratorTests

const DEIdentifier componentAID = 1000;
const DEIdentifier componentBID = 2000;
const DEIdentifier rectangleAID = 3000;

- (void)testLegacy
{
  // Test composition with nested components, regular component, and regular shape
  DTComposition c =
    DTComposition()
      .mainComponent(DTBasicLayerComponent("Component A1").sublayer(DTRectangle()).sublayer(DTRectangle()))
      .mainComponent(DTBasicLayerComponent("Component B").sublayer(DTRectangle()))
      .mainComponent(DTBasicLayerComponent("Component A2").sublayer(DTRectangle()))
      .mainComponent(DTBasicLayerComponent("Component A")
                       .sublayer(DTLayerComponentInstance("Component A2"))
                       .sublayer(DTLayerComponentInstance("Component A1")))
      .child(DTRectangle(rectangleAID))
      .child(DTLayerComponentInstance("Component B", componentBID))
      .child(DTLayerComponentInstance("Component A", componentAID));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);

  // get RenderState from engineBridge
  RenderState renderState = [testEditor getRenderState];

  // Root
  const auto &rootHierarchy = renderState.rootHierarchy();
  const auto &rootRenderLayer = renderState.getLayerMustCheckIfValid(rootHierarchy.layerPath);
  if (rootRenderLayer.isValid()) {
    XCTAssert(rootHierarchy.sublayers.size() == 3,
              @"Root should have 3 sublayers: component A, component B, and rectangle A");
    XCTAssert(rootRenderLayer.layerPath.depth() == 0, @"Root should have an empty PatchIndexPath");
  } else {
    XCTFail(@"Unable to find root render layer in render state.");
  }

  // Root -> Component A
  const auto &componentAHierarchy = rootHierarchy.sublayers.at(0);
  const auto &componentA = renderState.getLayerMustCheckIfValid(componentAHierarchy.layerPath);
  if (componentA.isValid()) {
    XCTAssert(componentAHierarchy.sublayers.size() == 2,
              @"Component A should have 2 sublayers: component A1 and component A2");
    XCTAssert(componentA.layerPath.depth() == 1, @"Component A should be 1 step away from the root");
  } else {
    XCTFail(@"Unable to find ComponentA render layer in render state.");
  }

  // Root -> Component A -> Component A1
  const auto &componentA1Hierarchy = componentAHierarchy.sublayers.at(0);
  const auto &componentA1 = renderState.getLayerMustCheckIfValid(componentA1Hierarchy.layerPath);
  if (componentA1.isValid()) {
    XCTAssert(componentA1Hierarchy.sublayers.size() == 2, @"Component A1 should have 2 rectangle shape sublayers");
    XCTAssert(componentA1.layerPath.depth() == 2, @"Component A1 should be 2 steps away from the root");
  } else {
    XCTFail(@"Unable to find ComponentA1 render layer in render state.");
  }

  // Root -> Component A -> Component A1 -> Rect 1
  const auto &componentA1Rect1Hierarchy = componentA1Hierarchy.sublayers.at(0);
  const auto &componentA1Rect1 = renderState.getLayerMustCheckIfValid(componentA1Rect1Hierarchy.layerPath);
  if (componentA1Rect1.isValid()) {
    XCTAssert(componentA1Rect1Hierarchy.sublayers.empty(),
              @"Component A1's first rectangle sublayer should have no sublayers");
    XCTAssert(componentA1Rect1.layerPath.depth() == 3,
              @"Component A1's first rectangle should be 3 away from the root");
  } else {
    XCTFail(@"Unable to find ComponentA1Rect1 render layer in render state.");
  }

  // Root -> Component A -> Component A1 -> Rect 2
  const auto &componentA1Rect2Hierarchy = componentA1Hierarchy.sublayers.at(1);
  const auto &componentA1Rect2 = renderState.getLayerMustCheckIfValid(componentA1Rect2Hierarchy.layerPath);
  if (componentA1Rect2.isValid()) {
    XCTAssert(componentA1Rect2Hierarchy.sublayers.empty(),
              @"Component A1's second rectangle sublayer should have no sublayers");
    XCTAssert(componentA1Rect2.layerPath.depth() == 3,
              @"Component A1's second rectangle should be 3 away from the root");
  } else {
    XCTFail(@"Unable to find ComponentA1Rect2 render layer in render state.");
  }

  // Root -> Component A -> Component A2
  const auto &componentA2Hierarchy = componentAHierarchy.sublayers.at(1);
  const auto &componentA2 = renderState.getLayerMustCheckIfValid(componentA2Hierarchy.layerPath);
  if (componentA2.isValid()) {
    XCTAssert(componentA2Hierarchy.sublayers.size() == 1, @"Component A2 should have 1 rectangle shape sublayer");
    XCTAssert(componentA2.layerPath.depth() == 2, @"Component A2 should be 2 steps away from the root");
  } else {
    XCTFail(@"Unable to find ComponentA2 render layer in render state.");
  }

  // Root -> Component A -> Component A2 -> Rect
  const auto &componentA2RectHierarchy = componentA2Hierarchy.sublayers.at(0);
  const auto &componentA2Rect = renderState.getLayerMustCheckIfValid(componentA2RectHierarchy.layerPath);
  if (componentA2Rect.isValid()) {
    XCTAssert(componentA2RectHierarchy.sublayers.empty(), @"Component A2's rectangle should have no sublayers");
    XCTAssert(componentA2Rect.layerPath.depth() == 3, @"Component A2's rectangle should be 3 steps away from the root");
  } else {
    XCTFail(@"Unable to find ComponentA2Rect render layer in render state.");
  }

  // Root -> Component B
  const auto &componentBHierarchy = rootHierarchy.sublayers.at(1);
  const auto &componentB = renderState.getLayerMustCheckIfValid(componentBHierarchy.layerPath);
  if (componentB.isValid()) {
    XCTAssert(componentBHierarchy.sublayers.size() == 1, @"Component B should have 1 rectangle shape sublayer");
    XCTAssert(componentB.layerPath.depth() == 1, @"Component B should be 1 away from the root");
  } else {
    XCTFail(@"Unable to find ComponentB render layer in render state.");
  }

  // Root -> Component B -> Rect
  const auto &componentBRectHierarchy = componentBHierarchy.sublayers.at(0);
  const auto &componentBRect = renderState.getLayerMustCheckIfValid(componentBRectHierarchy.layerPath);
  if (componentBRect.isValid()) {
    XCTAssert(componentBRectHierarchy.sublayers.empty(), @"Component B's rectangle sublayer should have no sublayers");
    XCTAssert(componentBRect.layerPath.depth() == 2, @"Component B's rectangle should be 2 away from the root");
  } else {
    XCTFail(@"Unable to find ComponentBRect render layer in render state.");
  }

  // Root -> Rect A
  const auto &rectangleAHierarchy = rootHierarchy.sublayers.at(2);
  const auto &rectangleA = renderState.getLayerMustCheckIfValid(rectangleAHierarchy.layerPath);
  if (rectangleA.isValid()) {
    XCTAssert(rectangleAHierarchy.sublayers.empty(), @"Rect A should have no sublayers");
    XCTAssert(rectangleA.layerPath.depth() == 1, @"Rect A should be 1 away from the root");
  } else {
    XCTFail(@"Unable to find RectangleA render layer in render state.");
  }
}

@end
