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

#import <DEDevice/DEDeviceInfo.h>
#import <EditorLib/DECanvasHitTestFilter.h>
#import <EditorLib/DEInsertionModel+BindingMutations.h>
#import <EditorLib/DEInsertionModel+LayerGroupingMutations.h>
#import <EditorTestInfra/DEPatchLibrary+TestUtils.h>
#import <EditorTestInfra/DTComposition.h>
#import <EngineTypeAdapter/objc_interop.h>
#import <Model/DECanvasStateModel.h>
#import <Model/DECommonPatches.h>
#import <Model/DECommonPorts.h>
#import <Model/DEComposition.h>
#import <Model/DELayer+Mutations.h>
#import <Model/DELayer+Utils.h>
#import <Model/DEPatchAndValuesModel.h>
#import <Model/DEPatchModel+Mutations.h>
#import <Model/DEPatchModel+Search.h>
#import <Utils/NSArray+DAdditions.h>
#import <diamond/foundation/builtins.h>

static const DEIdentifier DECanvasTestState = 1;

@interface DECanvasHitTestingTests : XCTestCase

@end

@implementation DECanvasHitTestingTests {
  DEPatchLibrary *_patchLibrary;
}

- (void)setUp
{
  _patchLibrary = [DEPatchLibrary readOnlyTestPatchLibrary];
}

- (void)testSimpleHitTestMapForCurrentContainer
{
  DTComposition c = DTComposition().child(
    DTScreen(100).canvas({.identifier = DECanvasTestState}).child(DTRectangle(1000)).child(DTRectangle(2000)));

  auto h = c.buildCompositionAndValues(_patchLibrary);
  DEComposition *compositon = h.composition;

  DECanvasHitTestFilter *filter = [DECanvasHitTestFilter hitTestFilterForCurrentContainer:compositon.root
                                                                             canvasStates:compositon.canvasStates];

  // Test that in our root/current container we have all the specified layers to hit
  NSSet<NSNumber *> *identifiers = [filter layersAvailableToHitInState:DECanvasTestState];
  NSSet<NSNumber *> *expected = [NSSet setWithObjects:@1000, @2000, nil];
  XCTAssertEqualObjects(identifiers, expected, @"Expected the set of layers to hit to contain all layers");
}

- (void)testHitTestMapWithGroup
{
  // Make a simple patch with some layers in a nested hierarchy
  DTComposition c = DTComposition().child(DTScreen(100)
                                            .canvas({.identifier = DECanvasTestState})
                                            .child(DTGroup(1000).child(DTRectangle(1001)))
                                            .child(DTRectangle(2000)));

  auto h = c.buildCompositionAndValues(_patchLibrary);
  DEComposition *compositon = h.composition;

  DECanvasHitTestFilter *filter = [DECanvasHitTestFilter hitTestFilterForCurrentContainer:compositon.root
                                                                             canvasStates:compositon.canvasStates];

  // Test that in our root/current container we have all the specified layers to hit
  NSSet<NSNumber *> *identifiers = [filter layersAvailableToHitInState:DECanvasTestState];
  NSSet<NSNumber *> *expected = [NSSet setWithObjects:@1000, @1001, @2000, nil];
  XCTAssertEqualObjects(identifiers, expected, @"Expected the set of layers to hit to contain all layers");
}

- (void)testHitTestWithSecondArtboard
{
  // Make a second artboard by using a screen layer
  DTComposition c = DTComposition()
                      .child(DTRectangle(1000))
                      .child(DTScreen(100).canvas({.identifier = DECanvasTestState}))
                      .child(DTScreen(2000).canvas({.identifier = 2000}).child(DTRectangle(2001)));

  auto h = c.buildCompositionAndValues(_patchLibrary);
  DEComposition *compositon = h.composition;

  DECanvasHitTestFilter *filter = [DECanvasHitTestFilter hitTestFilterForCurrentContainer:compositon.root
                                                                             canvasStates:compositon.canvasStates];

  // Test that in our root/current container we have all the specified layers to hit
  NSSet<NSNumber *> *identifiers = [filter layersAvailableToHitInState:DECanvasTestState];
  NSSet<NSNumber *> *expected = [NSSet setWithObjects:@1000, nil];
  XCTAssertEqualObjects(identifiers, expected, @"Expected the home state to just be able to hit patch with id 1000");

  // Test the second artboard
  identifiers = [filter layersAvailableToHitInState:2000];
  // This needs to hit also the top-level item in root.
  expected = [NSSet setWithObjects:@2001, @1000, nil];
  XCTAssertEqualObjects(
    identifiers, expected, @"Expected the second artboard to hit the children of the screen + the root item");
}

- (void)testHitTestFilteringOutColorAndGradientFills
{
  // Make a simple patch with some layers
  DTComposition c =
    DTComposition()
      .child(DTRectangle(1000))
      .child(
        DTScreen(4000).canvas({.identifier = DECanvasTestState}).child(DTGenericLayer(DEPatchPrototypeColorFill, 2000)))
      .child(DTScreen(3000)
               .canvas({.identifier = 3000})
               .child(DTRectangle(3001))
               .child(DTGenericLayer(DEPatchPrototypeGradientFill, 3002)));

  auto h = c.buildCompositionAndValues(_patchLibrary);
  DEComposition *compositon = h.composition;

  DECanvasHitTestFilter *filter = [DECanvasHitTestFilter hitTestFilterForCurrentContainer:compositon.root
                                                                             canvasStates:compositon.canvasStates];

  // Test that in our root/current container we have all the specified layers to hit
  NSSet<NSNumber *> *identifiers = [filter layersAvailableToHitInState:DECanvasTestState
                                                         excludeFilter:DECanvasFilterOutFillLayers()];
  NSSet<NSNumber *> *expected = [NSSet setWithObjects:@1000, nil];
  XCTAssertEqualObjects(identifiers, expected, @"Expected the color fill to be filtered out");

  identifiers = [filter layersAvailableToHitInState:3000 excludeFilter:DECanvasFilterOutFillLayers()];
  expected = [NSSet setWithObjects:@3001, @1000, nil];

  XCTAssertEqualObjects(identifiers, expected, @"Expected the artboard to filter out the gradient fill");
}

@end
