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
#import <Model/DECommonPatches.h>

using namespace diamond::engine;

@interface ReflectiveContainerRenderStateTests : XCTestCase
@end

@implementation ReflectiveContainerRenderStateTests

// A Reflective Container renders one merged glass from its Reflective Element
// children. Any non-element child is pruned from the render tree entirely
// (RenderStateBuilder::shouldSkipReflectiveContainerChild), so it never becomes a
// RenderLayer — a true no-op — while an element child is kept.
- (void)testReflectiveContainerPrunesNonElementChildren
{
  const DEIdentifier containerID = DEIdentifierCreate();
  const DEIdentifier elementID = DEIdentifierCreate();
  const DEIdentifier rectangleID = DEIdentifierCreate();

  DTComposition c =
    DTComposition().child(DTScreen().child(DTGenericLayer(DEPatchPrototypeReflectiveContainer, containerID)
                                             .child(DTGenericLayer(DEPatchPrototypeReflectiveElement, elementID))
                                             .child(DTRectangle(rectangleID))));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);

  RenderState renderState = [testEditor getRenderState];
  const auto &rootHierarchy = renderState.rootHierarchy();

  auto containerSub = rootHierarchy.subHierarchyFrom(PatchIndexPath(containerID, 0));
  XCTAssertTrue(containerSub.has_value(), @"container should be in the render state");

  bool hasElement = false;
  bool hasRectangle = false;
  for (const auto &sublayer : containerSub->subHierarchy.sublayers) {
    if (sublayer.layerPath == PatchIndexPath(elementID, 0)) {
      hasElement = true;
    }
    if (sublayer.layerPath == PatchIndexPath(rectangleID, 0)) {
      hasRectangle = true;
    }
  }

  XCTAssertTrue(hasElement, @"Reflective Element child should be present in the container's render sublayers");
  XCTAssertFalse(hasRectangle, @"Non-element child should be pruned from the container's render sublayers");
}

@end
