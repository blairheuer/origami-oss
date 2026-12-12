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

#import <DEReportObjC/DEReportObjC.h>
#import <EditorLib/DECanvasHitTestFilter.h>
#import <EditorTestInfra/DETestEditor.h>
#import <EditorTestInfra/DTComposition.h>
#import <Model/DECanvasStateModel.h>

using namespace diamond::engine;

@interface DEHitTestTests : XCTestCase
@end

@implementation DEHitTestTests

enum CompPatchAndLayerIds {
  lidArtboard1 = 96314,
  lidOuterRect = 90271,
  lidMainGroup = 92425,
  lidMaskedRect = 10683,
  lidMaskGroup = 17498,
  lidWhiteGroup = 12269,
  lidRedGroup = 81627,
  lidCyanGroup = 21814,
  lidInnerRect = 15442,
  lidGreenSquare = 40388,
  lidGraySquare = 15369,
  pidGreenInteraction = 90323,
};

enum class HitTestCompositionType {
  DeviceIsDesktopSize,
  DeviceIsPhoneSize,
  DeviceIsPhoneSizeWithExtendedCanvas,
};

/*
Creates a testing composition with a small variations:

 - Device and Phone are Desktop Size.
 - Device and Phone are Phone Size.
 - Device is Phone Size and Artboard is Desktop Size.

 In general it creates a composition of nested layers.
 */
- (DETestEditor *)createEditorForHitTestComposition:(const HitTestCompositionType)type
                      shouldRenderDisabledArtboards:(BOOL)shouldRenderDisabledArtboards
                                              error:(NSError **)error
{
  DTCanvasMetadata canvasMetadata = {.identifier = 100100};
  DTDevice device = {};
  switch (type) {
    case HitTestCompositionType::DeviceIsDesktopSize:
      device = {.screenSize = {1440., 900.}};
      break;
    case HitTestCompositionType::DeviceIsPhoneSize:
      break;
    case HitTestCompositionType::DeviceIsPhoneSizeWithExtendedCanvas:
      canvasMetadata = {.size = {1440., 900.}, .identifier = 100100};
      break;
    default:
      DE_SWITCH_UNEXPECTED_VALUE_REPORT(HitTestCompositionType, type);
      break;
  }

  DTComposition c =
    DTComposition()
      .device(device)
      .child(
        DTScreen(lidArtboard1)
          .canvas(canvasMetadata)
          .child(DTRectangle(lidOuterRect).position(DTAbsolute(1073.00, 121.00)).size(DTSize(171.00, 102.00)))
          .child(
            DTGroup(lidMainGroup)
              .position(DTAbsolute(615.00, 326.00))
              .size(DTSize(710.00, 544.00))
              .child(
                DTGroup(lidMaskGroup)
                  .mask(DTRectangle(lidMaskedRect).position(DTAbsolute(376.00, 367.00)).size(DTSize(103.00, 93.00)))
                  .position(DTAbsolute(429.00, 408.00))
                  .size(DTSize(97.00, 104.00)))
              .child(DTGroup(lidWhiteGroup)
                       .position(DTAbsolute(381.00, 147.00))
                       .size(DTSize(160.00, 152.00))
                       .child(DTGroup(lidRedGroup)
                                .position(DTAbsolute(38.00, 30.00))
                                .size(DTSize(103.00, 87.00))
                                .child(DTGroup(lidCyanGroup)
                                         .position(DTAbsolute(36.00, 28.00))
                                         .size(DTSize(49.00, 40.00))
                                         .child(DTRectangle(lidInnerRect)
                                                  .position(DTAbsolute(12.00, 15.00))
                                                  .size(DTSize(25.00, 19.00))))))
              .child(DTRectangle(lidGreenSquare).position(DTAbsolute(70.00, 309.00)).size(DTSize(145.00, 137.00)))
              .child(DTRectangle(lidGraySquare).position(DTAbsolute(122.00, 230.00)).size(DTSize(145.00, 137.00)))))
      .child(
        DTBuiltinPatch(Type::FLOAT, "Hover", diamond::fromNSString(DEPatchPrototypeInteraction), pidGreenInteraction)
          .input("Layer", Value(Unstructured(static_cast<DEIdentifier>(lidGreenSquare)))))
      .child(DTBuiltinPatch(Type::FLOAT, "Hover", diamond::fromNSString(DEPatchPrototypeInteraction))
               .input("Layer", Value(Unstructured(static_cast<DEIdentifier>(lidGraySquare)))))
      .child(DTBuiltinPatch(Type::FLOAT, "Hover", diamond::fromNSString(DEPatchPrototypeInteraction))
               .input("Layer", Value(Unstructured(static_cast<DEIdentifier>(lidRedGroup)))))
      .child(DTBuiltinPatch(Type::FLOAT, "Hover", diamond::fromNSString(DEPatchPrototypeInteraction))
               .input("Layer", Value(Unstructured(static_cast<DEIdentifier>(lidInnerRect)))));

  DETestEditor *testEditor =
    [DETestEditor editorFromTestComposition:c
                                   settings:{.shouldRenderDisabledArtboards = shouldRenderDisabledArtboards}
                                       test:self
                                      error:error];
  return testEditor;
}

- (void)testHoverHitTestingOveralppingSibling
{
  NSError *error = nil;
  DETestEditor *testEditor = [self createEditorForHitTestComposition:HitTestCompositionType::DeviceIsDesktopSize
                                       shouldRenderDisabledArtboards:NO
                                                               error:&error];
  XCTAssertNil(error, @"error %@", error.description);

  DRRenderStateInspector *rendererInspector = testEditor.rendererInspector.inspector;

  const CGPoint greenGrayIntersectionPt = {793., 656.};
  // This point would hit the green and gray square, but since green is in front, only that one should be returned.
  NSArray<DEPatchIndexPathModel *> *hoveredLayers =
    [rendererInspector hitLayerAndInteractiveAncestorsForPoint:greenGrayIntersectionPt];

  NSArray<DEPatchIndexPathModel *> *expected1 =
    @[ [DEPatchIndexPathModel modelWithEnginePatchIndexPath:PatchIndexPath(lidGreenSquare, 0)] ];

  XCTAssertEqualObjects(hoveredLayers, expected1);

  // Removing the interaction patch, although leaving the layers unchanged (green still on top of gray square) should let the hover hit test pass through until hitting gray square.

  DEEditor *editor = testEditor.editor;
  // Select the Green Interaction patch and delete it.
  [editor setFocus:[DEEditorFocus graphPatch:pidGreenInteraction]];
  [editor deleteSelectionWithPriorityRenderer:nil];

  // Step the renderer to update the renderer inspector.
  [testEditor evaluateAndWaitEditorUpdate:self];

  hoveredLayers = [rendererInspector hitLayerAndInteractiveAncestorsForPoint:greenGrayIntersectionPt];

  NSArray<DEPatchIndexPathModel *> *expected2 =
    @[ [DEPatchIndexPathModel modelWithEnginePatchIndexPath:PatchIndexPath(lidGraySquare, 0)] ];

  XCTAssertEqualObjects(hoveredLayers, expected2);
}

- (void)testHoverHitTestingParentAndChild
{
  // InnerRect is a grandchild of RedGroup, they both have hover interactions
  NSError *error = nil;
  DETestEditor *testEditor = [self createEditorForHitTestComposition:HitTestCompositionType::DeviceIsDesktopSize
                                       shouldRenderDisabledArtboards:NO
                                                               error:&error];
  XCTAssertNil(error, @"error %@", error.description);

  DRRenderStateInspector *rendererInspector = testEditor.rendererInspector.inspector;

  // This point hits the InnerRect and therefore it should return the hitTesting on both RedGroup and InnerRect.
  NSArray<DEPatchIndexPathModel *> *hoveredLayers =
    [rendererInspector hitLayerAndInteractiveAncestorsForPoint:{1092., 564.}];

  NSArray<DEPatchIndexPathModel *> *expected1 = @[
    [DEPatchIndexPathModel modelWithEnginePatchIndexPath:PatchIndexPath(lidInnerRect, 0)],
    [DEPatchIndexPathModel modelWithEnginePatchIndexPath:PatchIndexPath(lidRedGroup, 0)]
  ];

  XCTAssertEqualObjects(hoveredLayers, expected1);

  // This point hits the parent of InnerRect but not InnerRect, so it should only return RedGroup.
  hoveredLayers = [rendererInspector hitLayerAndInteractiveAncestorsForPoint:{1076., 544.}];

  NSArray<DEPatchIndexPathModel *> *expected2 =
    @[ [DEPatchIndexPathModel modelWithEnginePatchIndexPath:PatchIndexPath(lidRedGroup, 0)] ];

  XCTAssertEqualObjects(hoveredLayers, expected2);
}

- (void)testHitTestLayerPatchAndAncestorsForEditingForPoint
{
  NSError *error = nil;
  DETestEditor *testEditor = [self createEditorForHitTestComposition:HitTestCompositionType::DeviceIsDesktopSize
                                       shouldRenderDisabledArtboards:NO
                                                               error:&error];
  XCTAssertNil(error, @"error %@", error.description);

  DRRenderStateInspector *rendererInspector = testEditor.rendererInspector.inspector;

  DECanvasHitTestFilter *filter =
    [DECanvasHitTestFilter hitTestFilterForCurrentContainer:testEditor.modelController.composition.root
                                               canvasStates:testEditor.modelController.composition.canvasStates];

  DECanvasStateModel *canvasState = testEditor.modelController.composition.canvasStates.firstObject;
  XCTAssertNotNil(canvasState);
  const auto renderRootIdentifier = canvasState.renderRootIdentifier;

  // NOTE: see that we are using the same point as with testHoverHitTestingParentAndChild
  NSArray<DEPatchIndexPathModel *> *hitLayers = [rendererInspector
    hitTestLayerPatchAndAncestorsForEditing:{1092., 564.}
                                parentLayer:0
                                  loopIndex:0
                             rootIdentifier:renderRootIdentifier
                                   rootSize:canvasState.resizableSize
                                passingTest:[filter hitTestFilterForState:100100
                                                            excludeFilter:DECanvasFilterOutFillLayers()]];

  // hit layers for editing should return all layers in the hierarchy of InnerRect in the correct order of the hierarchy.
  NSArray<DEPatchIndexPathModel *> *expected1 = @[
    [DEPatchIndexPathModel modelWithEnginePatchIndexPath:PatchIndexPath(lidInnerRect, 0)],
    [DEPatchIndexPathModel modelWithEnginePatchIndexPath:PatchIndexPath(lidCyanGroup, 0)],
    [DEPatchIndexPathModel modelWithEnginePatchIndexPath:PatchIndexPath(lidRedGroup, 0)],
    [DEPatchIndexPathModel modelWithEnginePatchIndexPath:PatchIndexPath(lidWhiteGroup, 0)],
    [DEPatchIndexPathModel modelWithEnginePatchIndexPath:PatchIndexPath(lidMainGroup, 0)],
  ];

  XCTAssertEqualObjects(hitLayers, expected1);

  // Testing the hit test from a different parent should give a subset of the layers.
  hitLayers = [rendererInspector
    hitTestLayerPatchAndAncestorsForEditing:{1092., 564.}
                                parentLayer:lidRedGroup
                                  loopIndex:0
                             rootIdentifier:renderRootIdentifier
                                   rootSize:canvasState.resizableSize
                                passingTest:[filter hitTestFilterForState:100100
                                                            excludeFilter:DECanvasFilterOutFillLayers()]];

  NSArray<DEPatchIndexPathModel *> *expected2 = @[
    [DEPatchIndexPathModel modelWithEnginePatchIndexPath:PatchIndexPath(lidInnerRect, 0)],
    [DEPatchIndexPathModel modelWithEnginePatchIndexPath:PatchIndexPath(lidCyanGroup, 0)],
    [DEPatchIndexPathModel modelWithEnginePatchIndexPath:PatchIndexPath(lidRedGroup, 0)],
  ];

  XCTAssertEqualObjects(hitLayers, expected2);
}

- (void)testHitTestLayerPatchAndAncestorsForEditingForPointOnMasks
{
  NSError *error = nil;
  DETestEditor *testEditor = [self createEditorForHitTestComposition:HitTestCompositionType::DeviceIsDesktopSize
                                       shouldRenderDisabledArtboards:NO
                                                               error:&error];
  XCTAssertNil(error, @"error %@", error.description);

  DRRenderStateInspector *rendererInspector = testEditor.rendererInspector.inspector;

  DECanvasHitTestFilter *filter =
    [DECanvasHitTestFilter hitTestFilterForCurrentContainer:testEditor.modelController.composition.root
                                               canvasStates:testEditor.modelController.composition.canvasStates];

  DECanvasStateModel *canvasState = testEditor.modelController.composition.canvasStates.firstObject;
  XCTAssertNotNil(canvasState);
  const auto renderRootIdentifier = canvasState.renderRootIdentifier;

  // First we hit a point where the Mask and the masked layer intersect.
  // Only the masked layer should be returned from the hit testing. (with the MainGroup)
  NSArray<DEPatchIndexPathModel *> *hitLayers = [rendererInspector
    hitTestLayerPatchAndAncestorsForEditing:{1045., 765.}
                                parentLayer:0
                                  loopIndex:0
                             rootIdentifier:renderRootIdentifier
                                   rootSize:canvasState.resizableSize
                                passingTest:[filter hitTestFilterForState:100100
                                                            excludeFilter:DECanvasFilterOutFillLayers()]];

  NSArray<DEPatchIndexPathModel *> *expected1 = @[
    [DEPatchIndexPathModel modelWithEnginePatchIndexPath:PatchIndexPath(lidMaskedRect, 0)],
    [DEPatchIndexPathModel modelWithEnginePatchIndexPath:PatchIndexPath(lidMainGroup, 0)],
  ];

  XCTAssertEqualObjects(hitLayers, expected1);

  // Hitting a point that is only within the bounds of the masked layer but not on the mask
  // should return nothing but the MainGroup
  hitLayers = [rendererInspector
    hitTestLayerPatchAndAncestorsForEditing:{1040, 725.}
                                parentLayer:0
                                  loopIndex:0
                             rootIdentifier:renderRootIdentifier
                                   rootSize:canvasState.resizableSize
                                passingTest:[filter hitTestFilterForState:100100
                                                            excludeFilter:DECanvasFilterOutFillLayers()]];

  NSArray<DEPatchIndexPathModel *> *expected2 =
    @[ [DEPatchIndexPathModel modelWithEnginePatchIndexPath:PatchIndexPath(lidMainGroup, 0)] ];

  XCTAssertEqualObjects(hitLayers, expected2);

  // Hitting a point that is only within the bounds of the mask but not the masked layer
  // should return the mask (and the MainGroup)
  hitLayers = [rendererInspector
    hitTestLayerPatchAndAncestorsForEditing:{1110., 797.}
                                parentLayer:0
                                  loopIndex:0
                             rootIdentifier:renderRootIdentifier
                                   rootSize:canvasState.resizableSize
                                passingTest:[filter hitTestFilterForState:100100
                                                            excludeFilter:DECanvasFilterOutFillLayers()]];

  NSArray<DEPatchIndexPathModel *> *expected3 = @[
    [DEPatchIndexPathModel modelWithEnginePatchIndexPath:PatchIndexPath(lidMaskGroup, 0)],
    [DEPatchIndexPathModel modelWithEnginePatchIndexPath:PatchIndexPath(lidMainGroup, 0)]
  ];

  XCTAssertEqualObjects(hitLayers, expected3);
}

- (void)testHitTestLayerPatchAndAncestorsForEditingForRectArtboardLevel
{
  NSError *error = nil;
  DETestEditor *testEditor = [self createEditorForHitTestComposition:HitTestCompositionType::DeviceIsDesktopSize
                                       shouldRenderDisabledArtboards:YES
                                                               error:&error];
  XCTAssertNil(error, @"error %@", error.description);

  DRRenderStateInspector *rendererInspector = testEditor.rendererInspector.inspector;

  DECanvasHitTestFilter *filter =
    [DECanvasHitTestFilter hitTestFilterForCurrentContainer:testEditor.modelController.composition.root
                                               canvasStates:testEditor.modelController.composition.canvasStates];

  DECanvasStateModel *canvasState = testEditor.modelController.composition.canvasStates.firstObject;
  XCTAssertNotNil(canvasState);
  const auto renderRootIdentifier = canvasState.renderRootIdentifier;

  // This should only return the two siblings directly at the artboard level: MainGroup and OuterRect.
  NSArray<NSArray<DEPatchIndexPathModel *> *> *hitLayers = [rendererInspector
    hitTestLayerPatchAndAncestorsForEditingInRect:{{962., 104.}, {148, 419.}}
                                      parentLayer:lidArtboard1
                                        loopIndex:0
                                   rootIdentifier:renderRootIdentifier
                                         rootSize:canvasState.resizableSize
                                      passingTest:[filter hitTestFilterForState:100100
                                                                  excludeFilter:DECanvasFilterOutFillLayers()]];

  NSArray<NSArray<DEPatchIndexPathModel *> *> *expected1 = @[
    @[
      [DEPatchIndexPathModel modelWithEnginePatchIndexPath:PatchIndexPath(lidMainGroup, 0)],
    ],
    @[
      [DEPatchIndexPathModel modelWithEnginePatchIndexPath:PatchIndexPath(lidOuterRect, 0)],
    ]
  ];

  XCTAssertEqualObjects(hitLayers, expected1);
}

- (void)testHitTestLayerPatchAndAncestorsForEditingForRectGroupLevel
{
  NSError *error = nil;
  DETestEditor *testEditor = [self createEditorForHitTestComposition:HitTestCompositionType::DeviceIsDesktopSize
                                       shouldRenderDisabledArtboards:YES
                                                               error:&error];
  XCTAssertNil(error, @"error %@", error.description);

  DRRenderStateInspector *rendererInspector = testEditor.rendererInspector.inspector;

  DECanvasHitTestFilter *filter =
    [DECanvasHitTestFilter hitTestFilterForCurrentContainer:testEditor.modelController.composition.root
                                               canvasStates:testEditor.modelController.composition.canvasStates];

  DECanvasStateModel *canvasState = testEditor.modelController.composition.canvasStates.firstObject;
  XCTAssertNotNil(canvasState);
  const auto renderRootIdentifier = canvasState.renderRootIdentifier;

  // This region at the bottom-right touches on the intersection of the MaskedRect and MaskGroup
  // In this type of hit testing it would add both to the hit testing (along with the GraySquare and the WhiteGroup that are also within the bounds of th rect)
  NSArray<NSArray<DEPatchIndexPathModel *> *> *hitLayers = [rendererInspector
    hitTestLayerPatchAndAncestorsForEditingInRect:{{876., 534.}, {174, 209.}}
                                      parentLayer:lidMainGroup
                                        loopIndex:0
                                   rootIdentifier:renderRootIdentifier
                                         rootSize:canvasState.resizableSize
                                      passingTest:[filter hitTestFilterForState:100100
                                                                  excludeFilter:DECanvasFilterOutFillLayers()]];

  NSArray<NSArray<DEPatchIndexPathModel *> *> *expected1 = @[
    @[
      [DEPatchIndexPathModel modelWithEnginePatchIndexPath:PatchIndexPath(lidGraySquare, 0)],
    ],
    @[
      [DEPatchIndexPathModel modelWithEnginePatchIndexPath:PatchIndexPath(lidWhiteGroup, 0)],
    ],
    @[
      [DEPatchIndexPathModel modelWithEnginePatchIndexPath:PatchIndexPath(lidMaskedRect, 0)],
    ],
    @[
      [DEPatchIndexPathModel modelWithEnginePatchIndexPath:PatchIndexPath(lidMaskGroup, 0)],
    ]
  ];

  XCTAssertEqualObjects(hitLayers, expected1);
}

- (void)testHitTestLayerPatchAndAncestorsForEditingOutOfBounds
{
  NSError *error = nil;
  DETestEditor *testEditor = [self createEditorForHitTestComposition:HitTestCompositionType::DeviceIsPhoneSize
                                       shouldRenderDisabledArtboards:YES
                                                               error:&error];
  XCTAssertNil(error, @"error %@", error.description);

  DRRenderStateInspector *rendererInspector = testEditor.rendererInspector.inspector;

  DECanvasHitTestFilter *filter =
    [DECanvasHitTestFilter hitTestFilterForCurrentContainer:testEditor.modelController.composition.root
                                               canvasStates:testEditor.modelController.composition.canvasStates];

  DECanvasStateModel *canvasState = testEditor.modelController.composition.canvasStates.firstObject;
  XCTAssertNotNil(canvasState);
  const auto renderRootIdentifier = canvasState.renderRootIdentifier;

  // NOTE: see that we are using the same point as with testHoverHitTestingParentAndChild
  NSArray<DEPatchIndexPathModel *> *hitLayers = [rendererInspector
    hitTestLayerPatchAndAncestorsForEditing:{1092., 564.}
                                parentLayer:0
                                  loopIndex:0
                             rootIdentifier:renderRootIdentifier
                                   rootSize:canvasState.resizableSize
                                passingTest:[filter hitTestFilterForState:100100
                                                            excludeFilter:DECanvasFilterOutFillLayers()]];

  // The layers technically exist within the boundaries of the point, but are clipped by the Device size, so the point is out of bounds and should return no hitLayers.
  XCTAssertEqual(hitLayers.count, 0);
}

- (void)testHitTestLayerPatchAndAncestorsForEditingOnExtendedCanvasSize
{
  NSError *error = nil;
  DETestEditor *testEditor =
    [self createEditorForHitTestComposition:HitTestCompositionType::DeviceIsPhoneSizeWithExtendedCanvas
              shouldRenderDisabledArtboards:YES
                                      error:&error];
  XCTAssertNil(error, @"error %@", error.description);

  DRRenderStateInspector *rendererInspector = testEditor.rendererInspector.inspector;

  DECanvasHitTestFilter *filter =
    [DECanvasHitTestFilter hitTestFilterForCurrentContainer:testEditor.modelController.composition.root
                                               canvasStates:testEditor.modelController.composition.canvasStates];

  DECanvasStateModel *canvasState = testEditor.modelController.composition.canvasStates.firstObject;
  XCTAssertNotNil(canvasState);
  const auto renderRootIdentifier = canvasState.renderRootIdentifier;

  // NOTE: see that we are using the same point as with testHoverHitTestingParentAndChild
  NSArray<DEPatchIndexPathModel *> *hitLayers = [rendererInspector
    hitTestLayerPatchAndAncestorsForEditing:{1092., 564.}
                                parentLayer:0
                                  loopIndex:0
                             rootIdentifier:renderRootIdentifier
                                   rootSize:canvasState.resizableSize
                                passingTest:[filter hitTestFilterForState:100100
                                                            excludeFilter:DECanvasFilterOutFillLayers()]];

  // Despite the point being outside of the device size, since this was configured with an extended Canvas size, Hit layers for editing should return all layers in the hierarchy of InnerRect in the correct order of the hierarchy.
  NSArray<DEPatchIndexPathModel *> *expected1 = @[
    [DEPatchIndexPathModel modelWithEnginePatchIndexPath:PatchIndexPath(lidInnerRect, 0)],
    [DEPatchIndexPathModel modelWithEnginePatchIndexPath:PatchIndexPath(lidCyanGroup, 0)],
    [DEPatchIndexPathModel modelWithEnginePatchIndexPath:PatchIndexPath(lidRedGroup, 0)],
    [DEPatchIndexPathModel modelWithEnginePatchIndexPath:PatchIndexPath(lidWhiteGroup, 0)],
    [DEPatchIndexPathModel modelWithEnginePatchIndexPath:PatchIndexPath(lidMainGroup, 0)],
  ];
  XCTAssertEqualObjects(hitLayers, expected1);
}

@end
