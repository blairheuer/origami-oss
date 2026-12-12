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

using namespace diamond::engine;

@interface RenderLayerHierarchyTests : XCTestCase
@end

@implementation RenderLayerHierarchyTests

- (void)testSubLayerHierarchy
{
  const DEIdentifier rectangleID = DEIdentifierCreate();
  const DEIdentifier groupToBeFoundID = DEIdentifierCreate();

  DTComposition c = DTComposition().child(
    DTScreen().child(DTGroup().child(DTGroup().child(DTGroup(groupToBeFoundID).child(DTRectangle(rectangleID))))));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);

  // get RenderState from engineBridge
  RenderState renderState = [testEditor getRenderState];

  PatchIndexPath groupindexPath = PatchIndexPath(groupToBeFoundID, 0);
  PatchIndexPath rectIndexPath = PatchIndexPath(rectangleID, 0);

  // Root
  const auto &rootHierarchy = renderState.rootHierarchy();

  auto testSubHierarchy = rootHierarchy.subHierarchyFrom(groupindexPath);

  if (testSubHierarchy.has_value()) {
    XCTAssertEqual(testSubHierarchy->index, 0);
    XCTAssertFalse(testSubHierarchy->mask);
    XCTAssertEqual(testSubHierarchy->subHierarchy.layerPath, groupindexPath);
    XCTAssertEqual(testSubHierarchy->subHierarchy.sublayers.front().layerPath, rectIndexPath);
  } else {
    XCTFail(@"Unable to find subhierarchy in the render state.");
  }
}

- (void)testSubLayerHierarchyWithMasks
{
  const DEIdentifier groupToBeFoundID = DEIdentifierCreate();
  const DEIdentifier rectangleID = DEIdentifierCreate();

  DTComposition c = DTComposition().child(DTRectangle()
                                            .mask(DTRectangle())
                                            .mask(DTGroup(groupToBeFoundID).child(DTRectangle(rectangleID)))
                                            .mask(DTRectangle()));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);

  // get RenderState from engineBridge
  RenderState renderState = [testEditor getRenderState];

  PatchIndexPath groupindexPath = PatchIndexPath(groupToBeFoundID, 0);
  PatchIndexPath rectIndexPath = PatchIndexPath(rectangleID, 0);

  // Root
  const auto &rootHierarchy = renderState.rootHierarchy();

  auto testSubHierarchy = rootHierarchy.subHierarchyFrom(groupindexPath);

  if (testSubHierarchy.has_value()) {
    XCTAssertEqual(testSubHierarchy->index, 1);
    XCTAssertTrue(testSubHierarchy->mask);
    XCTAssertEqual(testSubHierarchy->subHierarchy.layerPath, groupindexPath);
    XCTAssertEqual(testSubHierarchy->subHierarchy.sublayers.front().layerPath, rectIndexPath);
  } else {
    XCTFail(@"Unable to find subhierarchy in the render state.");
  }
}

- (void)testSubLayerHierarchyWithComponents
{
  const DEIdentifier componentAID = 1000;
  const DEIdentifier componentBID = 2000;
  const DEIdentifier instanceA1ID = 300303;
  const DEIdentifier groupToBeFoundID = 985785;

  // Test composition with nested components
  DTComposition c = DTComposition()
                      .mainComponent(DTBasicLayerComponent("Component A1")
                                       .sublayer(DTRectangle())
                                       .sublayer(DTRectangle())
                                       .sublayer(DTRectangle())
                                       .sublayer(DTGroup(groupToBeFoundID).child(DTRectangle().mask(DTGroup())))
                                       .sublayer(DTRectangle())
                                       .sublayer(DTRectangle()))
                      .mainComponent(DTBasicLayerComponent("Component B").sublayer(DTRectangle()))
                      .mainComponent(DTBasicLayerComponent("Component A2").sublayer(DTRectangle()))
                      .mainComponent(DTBasicLayerComponent("Component A")
                                       .sublayer(DTLayerComponentInstance("Component A2"))
                                       .sublayer(DTLayerComponentInstance("Component A1", instanceA1ID)))
                      .child(DTRectangle())
                      .child(DTLayerComponentInstance("Component B", componentBID))
                      .child(DTLayerComponentInstance("Component A", componentAID));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);

  // get RenderState from engineBridge
  RenderState renderState = [testEditor getRenderState];

  PatchIndexPath indexPath = PatchIndexPath(componentAID, 0);
  indexPath = indexPath.child(instanceA1ID, 0);
  indexPath = indexPath.child(groupToBeFoundID, 0);

  // Root
  const auto &rootHierarchy = renderState.rootHierarchy();

  auto testSubHierarchy = rootHierarchy.subHierarchyFrom(indexPath);

  if (testSubHierarchy.has_value()) {
    XCTAssertEqual(testSubHierarchy->index, 2); // it has to be in 2nd position as the layer hierarchy is reversed
    XCTAssertFalse(testSubHierarchy->mask);
    XCTAssertEqual(testSubHierarchy->subHierarchy.layerPath, indexPath);
  } else {
    XCTFail(@"Unable to find subhierarchy in the render state.");
  }
}

@end
