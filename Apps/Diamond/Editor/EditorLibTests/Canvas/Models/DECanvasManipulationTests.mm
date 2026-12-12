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

#import <vector>

#import <XCTest/XCTest.h>

#import <EditorLib/DECanvasGuidesModel.h>
#import <EditorLib/DECanvasLayerModel.h>
#import <EditorLib/DECanvasLayerState.h>
#import <EditorLib/DECanvasLayerValues.h>
#import <EditorLib/DECanvasResizeLayerOperation.h>
#import <EditorLib/DELayerResizeGestureRecognizer.h>
#import <Model/DEValue.h>
#import <Model/DEValueType.h>

@interface DECanvasManipulationTests : XCTestCase
@end

@implementation DECanvasManipulationTests

- (void)testCreatingLayerValuesBasedOnBoundingRects
{
  // These tests verify that we correctly go from a bounding box + transform to Origami position, size + rotation

  struct DECanvasManipulationTestsTestResult {
    DEFloatVec3 position = {0.0, 0.0, 0.0};
    DEFloatVec2 size = {0.0, 0.0};
    DEFloatVec3 rotation = {0.0, 0.0, 0.0};
  };

  struct DECanvasManipulationTestsTestInfo {
    CGRect boundingRect = CGRectZero;
    CATransform3D transform = CATransform3DIdentity;
    DEFloatVec3 scale = diamond::engine::FloatVec3Ones;
    DEFloatVec2 anchor = {0.0, 0.0};
    DEFloatVec3 pivot = {0.0, 0.0, 0.0};

    DECanvasManipulationTestsTestResult result;
  };

  DECanvasLayerInitialState * (^mockState)(const DECanvasManipulationTestsTestInfo &) =
    ^(const DECanvasManipulationTestsTestInfo &info) {
      // We pass some test result properties in here too as they won't change so no need to have them defined twice
      return [DECanvasLayerInitialState
        stateWithLayerModel:nil
               boundingRect:info.boundingRect
                  transform:info.transform
                   position:info.result.position
                       size:[DEValue valueWithDimensionVec2:diamond::engine::DimensionVec2Make(
                                                              {info.result.size.x, info.result.size.y})]
                   rotation:info.result.rotation
                     anchor:info.anchor
                      pivot:info.pivot
                      scale:info.scale];
    };

  const std::vector<DECanvasManipulationTestsTestInfo> tests = {
    {// Simple unrotated layer with anchor and pivot set to {0,0}
     .boundingRect = CGRectMake(0, 0, 300, 300),
     .result = {.position = {0, 0, 0}, .size = {300, 300}, .rotation = {0, 0, 0}}},
    {// Simple unrotated layer with different anchor and pivot
     .boundingRect = CGRectMake(0, 0, 300, 300),
     .anchor = {0.5, 0.5},
     .result = {.position = {-37.5, -183.5, 0}, .size = {300, 300}, .rotation = {0, 0, 0}}},
    {// Unrotated layer but scaled pivot (shouldn't affect Origami position!)
     .boundingRect = CGRectMake(0, 0, 300, 300),
     .anchor = {0.5, 0.5},
     .pivot = {1, 1},
     .scale = {0.3, 0.3, 0.3},
     .result = {.position = {-37.5, -183.5, 0}, .size = {300, 300}, .rotation = {0, 0, 0}}},
    {// Test with other anchors
     .boundingRect = CGRectMake(0, 0, 300, 300),
     .anchor = {1, 1},
     .result = {.position = {-75, -367, 0}, .size = {300, 300}, .rotation = {0, 0, 0}}},
    {// Test rotation
     .boundingRect = CGRectMake(0, 0, 300, 300),
     .transform = CATransform3DMakeRotation(45. / 180. * M_PI, 0, 0, 1),
     .result = {.position = {0, 0, 0}, .size = {300, 300}, .rotation = {0, 0, 45.}}}};
  DEManipulationConstraints manipulationConstraints = {
    .canModifyOriginX = true,
    .canModifyOriginY = true,
    .canModifyWidth = true,
    .canModifyHeight = true,
  };

  for (const auto &t : tests) {
    DECanvasLayerInitialState *state = mockState(t);
    DECanvasLayerValues *values = [DECanvasLayerValues
            layerValuesForState:[state stateWithBoundingRect:state.boundingRect]
                     snapResult:[DECanvasSnapResult nullSnapResultWithManipulationConstraints:manipulationConstraints
                                                                          allGuidesConsidered:@[]]
                    screenScale:2
           shouldRoundPositionX:YES
           shouldRoundPositionY:YES
           shouldRoundSizeWidth:YES
          shouldRoundSizeHeight:YES
      rotationRoundingPrecision:0.1];

    const DECanvasManipulationTestsTestResult &result = t.result;
    XCTAssertTrue(values.position == result.position, @"Expected positions to be equal");
    DEValue *expected =
      [DEValue valueWithDimensionVec2:diamond::engine::DimensionVec2Make({result.size.x, result.size.y})];
    XCTAssertEqualObjects(values.size, expected, @"Expected sizes to be equal");
    XCTAssertTrue(values.rotation == result.rotation, @"Expected rotations to be equal");
  }
}

@end
