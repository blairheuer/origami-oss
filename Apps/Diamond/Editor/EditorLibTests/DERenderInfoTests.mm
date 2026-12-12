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
#import <EngineTypeAdapter/CATransform3DFromFloatMat4.h>
#import <Renderer/DREditingLayerInfo.h>
#import <Renderer/DRRenderer.h>
#import <Utils/CGGeometry+DAdditions.h>
#import <diamond/utils/math.h>

using namespace diamond::engine;

static constexpr CGFloat tolerance = 0.5;

@interface DERenderInfoTests : XCTestCase

@end

@implementation DERenderInfoTests

- (void)testLayerInfo
{
  const DEIdentifier rectangleID = DEIdentifierCreate();

  DTComposition c = DTComposition().child(DTScreen().child(
    DTGroup()
      .position(DTAbsolute(60.00, 128.00))
      .size(DTSize(250.00, 350.00))
      .transform({.rotation = 90.})
      .child(DTGroup()
               .position(DTAbsolute(35.00, 56.00))
               .size(DTSize(193.00, 218.00))
               .transform({.scale = 0.45})
               .child(DTGroup()
                        .position(DTAbsolute(54.00, 80.00))
                        .size(DTSize(118.00, 104.00))
                        .transform({.rotation = 45.})
                        .child(DTRectangle(rectangleID)
                                 .position(DTAbsolute(38.00, 50.00))
                                 .size(DTSize(51.00, 41.00))
                                 .transform({.rotation = -45., .scale = 1.2, .pivot = CGPointMake(0.5, 1.)}))))));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);

  DREditingLayerInfo *layerInfo = [testEditor layerInfoForEditingForLayerPatch:rectangleID loopIndex:0];

  FloatMat4 expectedTransform;
  expectedTransform.m[0] = 0.5397970771041201;
  expectedTransform.m[1] = 0.01480255213970392;
  expectedTransform.m[2] = 0;
  expectedTransform.m[3] = 0;
  expectedTransform.m[4] = -0.01480255213970392;
  expectedTransform.m[5] = 0.5397970771041201;
  expectedTransform.m[6] = 0;
  expectedTransform.m[7] = 0;
  expectedTransform.m[8] = 0;
  expectedTransform.m[9] = 0;
  expectedTransform.m[10] = 0.54;
  expectedTransform.m[11] = 0;
  expectedTransform.m[12] = 187.0540286966058;
  expectedTransform.m[13] = 298.8408509380286;
  expectedTransform.m[14] = 0;
  expectedTransform.m[15] = 1;

  const auto transformsFromRoot = diamond::renderer::FloatMat4FromCATransform3D(layerInfo.transformsFromRoot);
  XCTAssertEqual(expectedTransform, transformsFromRoot);

  const CGRect expectedBoundingRectInRoot = {{186.44712405887799, 298.84085093802861},
                                             {28.136555570037956, 22.8866103203938}};
  XCTAssertTrue(CGRectEqualToRectWithTolerance(layerInfo.boundingRectInRoot, expectedBoundingRectInRoot, tolerance));

  const CGRect untransformedBoundingRectInRoot = {{174.71194952503305, 280.34999617885995}, {51, 41}};
  XCTAssertTrue(CGRectEqualToRectWithTolerance(
    layerInfo.untransformedBoundingRectInRoot, untransformedBoundingRectInRoot, tolerance));

  const CGRect textBoundingRectInRoot = expectedBoundingRectInRoot;
  XCTAssertTrue(CGRectEqualToRectWithTolerance(layerInfo.textBoundingRectInRoot, textBoundingRectInRoot, tolerance));

  const CGRect parentBoundingRectInRoot = {{171.40065212399065, 279.24226359426444},
                                           {55.01904169804078, 48.978637683811201}};
  XCTAssertTrue(
    CGRectEqualToRectWithTolerance(layerInfo.parentBoundingRectInRoot, parentBoundingRectInRoot, tolerance));

  const diamond::engine::FloatVec3 expectedPosition = {38, 50, 0};
  XCTAssertEqual(layerInfo.position, expectedPosition);

  const diamond::engine::Point expectedAnchor = {0, 0};
  XCTAssertEqual(layerInfo.anchorPoint, expectedAnchor);

  const diamond::engine::FloatVec3 expectedPivot = {0.5, 1, 0};
  XCTAssertEqual(layerInfo.pivotPoint, expectedPivot);

  // rotation is in radians.
  const diamond::engine::FloatVec3 expectedRotation = {0, 0, -0.7853981633974483};
  XCTAssertEqual(layerInfo.rotation, expectedRotation);

  const diamond::engine::FloatVec3 expectedScale = {1.2, 1.2, 1.2};
  XCTAssertEqual(layerInfo.scale, expectedScale);
}

- (void)testLayerInfoWithText
{
  const DEIdentifier textLabelID = DEIdentifierCreate();

  DTComposition c = DTComposition().child(
    DTScreen().child(DTGroup()
                       .position(DTAbsolute(60.00, 128.00))
                       .size(DTSize(250.00, 350.00))
                       .transform({.rotation = 90.})
                       .child(DTGroup()
                                .position(DTAbsolute(35.00, 56.00))
                                .size(DTSize(193.00, 218.00))
                                .transform({.scale = 0.45})
                                .child(DTGroup()
                                         .position(DTAbsolute(54.00, 80.00))
                                         .size(DTSize(118.00, 104.00))
                                         .transform({.rotation = 45.})
                                         .child(DTGroup()
                                                  .position(DTAbsolute(-8.00, 41.00))
                                                  .size(DTSize(DTAuto(27.00), DTAuto(27.00)))
                                                  .transform({.rotation = -90})
                                                  .layout({.enable = true})
                                                  .child(DTText(textLabelID).text("Hello World")))))));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);

  DREditingLayerInfo *layerInfo = [testEditor layerInfoForEditingForLayerPatch:textLabelID loopIndex:0];

  FloatMat4 expectedTransform;
  expectedTransform.m[0] = 0.4499577224106978;
  expectedTransform.m[1] = 0.006168309572118367;
  expectedTransform.m[2] = 0;
  expectedTransform.m[3] = 0;
  expectedTransform.m[4] = -0.006168309572118367;
  expectedTransform.m[5] = 0.4499577224106978;
  expectedTransform.m[6] = 0;
  expectedTransform.m[7] = 0;
  expectedTransform.m[8] = 0;
  expectedTransform.m[9] = 0;
  expectedTransform.m[10] = 0.45;
  expectedTransform.m[11] = 0;
  expectedTransform.m[12] = 168.8716630399501;
  expectedTransform.m[13] = 298.0058226750534;
  expectedTransform.m[14] = 0;
  expectedTransform.m[15] = 1;

  const auto transformsFromRoot = diamond::renderer::FloatMat4FromCATransform3D(layerInfo.transformsFromRoot);
  XCTAssertEqual(expectedTransform, transformsFromRoot);

  const CGRect expectedBoundingRectInRoot = {{168.66197991959274, 297.54337330315025}, {34.061334158791112, 8.6}};
  XCTAssertTrue(CGRectEqualToRectWithTolerance(layerInfo.boundingRectInRoot, expectedBoundingRectInRoot, tolerance));

  const CGRect untransformedBoundingRectInRoot = {{148.19264699898832, 293.56177492449876}, {75, 17}};
  XCTAssertTrue(CGRectEqualToRectWithTolerance(
    layerInfo.untransformedBoundingRectInRoot, untransformedBoundingRectInRoot, tolerance));

  const CGRect textBoundingRectInRoot = expectedBoundingRectInRoot;
  XCTAssertTrue(CGRectEqualToRectWithTolerance(layerInfo.textBoundingRectInRoot, textBoundingRectInRoot, tolerance));

  const CGRect parentBoundingRectInRoot = expectedBoundingRectInRoot;
  XCTAssertTrue(
    CGRectEqualToRectWithTolerance(layerInfo.parentBoundingRectInRoot, parentBoundingRectInRoot, tolerance));

  const diamond::engine::FloatVec3 expectedPosition = {0, 0, 0};
  XCTAssertEqual(layerInfo.position, expectedPosition);

  const diamond::engine::Point expectedAnchor = {0, 0};
  XCTAssertEqual(layerInfo.anchorPoint, expectedAnchor);

  const diamond::engine::FloatVec3 expectedPivot = {0.5, 0.5, 0};
  XCTAssertEqual(layerInfo.pivotPoint, expectedPivot);

  // rotation is in radians.
  const diamond::engine::FloatVec3 expectedRotation = {0, 0, 0};
  XCTAssertEqual(layerInfo.rotation, expectedRotation);

  const diamond::engine::FloatVec3 expectedScale = FloatVec3Ones;
  XCTAssertEqual(layerInfo.scale, expectedScale);
}

- (void)testLayerInfoWithTextCapHeight
{
  const DEIdentifier textLabelID = DEIdentifierCreate();

  DTComposition c = DTComposition().child(
    DTScreen().child(DTGroup()
                       .position(DTAbsolute(60.00, 128.00))
                       .size(DTSize(250.00, 350.00))
                       .transform({.rotation = 90.})
                       .child(DTGroup()
                                .position(DTAbsolute(35.00, 56.00))
                                .size(DTSize(193.00, 218.00))
                                .transform({.scale = 0.45})
                                .child(DTGroup()
                                         .position(DTAbsolute(54.00, 80.00))
                                         .size(DTSize(118.00, 104.00))
                                         .transform({.rotation = 45.})
                                         .child(DTGroup()
                                                  .position(DTAbsolute(-8.00, 41.00))
                                                  .size(DTSize(DTAuto(27.00), DTAuto(27.00)))
                                                  .transform({.rotation = -90})
                                                  .input(DELayerPortTag::LayoutWithCapHeightBaseline, Value(true))
                                                  .layout({.enable = true})
                                                  .child(DTText(textLabelID).text("Hello World")))))));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);

  DREditingLayerInfo *layerInfo = [testEditor layerInfoForEditingForLayerPatch:textLabelID loopIndex:0];

  FloatMat4 expectedTransform;
  expectedTransform.m[0] = 0.4499577224106978;
  expectedTransform.m[1] = 0.006168309572118367;
  expectedTransform.m[2] = 0;
  expectedTransform.m[3] = 0;
  expectedTransform.m[4] = -0.006168309572118367;
  expectedTransform.m[5] = 0.4499577224106978;
  expectedTransform.m[6] = 0;
  expectedTransform.m[7] = 0;
  expectedTransform.m[8] = 0;
  expectedTransform.m[9] = 0;
  expectedTransform.m[10] = 0.45;
  expectedTransform.m[11] = 0;
  expectedTransform.m[12] = 168.9411725046421;
  expectedTransform.m[13] = 296.1461200977452;
  expectedTransform.m[14] = 0;
  expectedTransform.m[15] = 1;

  const auto transformsFromRoot = diamond::renderer::FloatMat4FromCATransform3D(layerInfo.transformsFromRoot);
  XCTAssertEqual(expectedTransform, transformsFromRoot);

  const CGRect expectedBoundingRectInRoot = {{168.73148938428466, 295.68367072584203}, {34.061334158791112, 8.6}};
  XCTAssertTrue(CGRectEqualToRectWithTolerance(layerInfo.boundingRectInRoot, expectedBoundingRectInRoot, tolerance));

  const CGRect untransformedBoundingRectInRoot = {{148.26215646368024, 291.70207234719055}, {75, 17}};
  XCTAssertTrue(CGRectEqualToRectWithTolerance(
    layerInfo.untransformedBoundingRectInRoot, untransformedBoundingRectInRoot, tolerance));

  const CGRect textBoundingRectInRoot = {{168.79399323957, 297.54457986100738}, {33.929320838813851, 5.4}};
  XCTAssertTrue(CGRectEqualToRectWithTolerance(layerInfo.textBoundingRectInRoot, textBoundingRectInRoot, tolerance));

  const CGRect parentBoundingRectInRoot = {{168.79399323957, 297.54457986100738}, {33.929320838813851, 5.4}};
  XCTAssertTrue(
    CGRectEqualToRectWithTolerance(layerInfo.parentBoundingRectInRoot, parentBoundingRectInRoot, tolerance));

  const diamond::engine::FloatVec3 expectedPosition = {0, -4.1357421875, 0};
  XCTAssertEqual(layerInfo.position, expectedPosition);

  const diamond::engine::Point expectedAnchor = {0, 0};
  XCTAssertEqual(layerInfo.anchorPoint, expectedAnchor);

  const diamond::engine::FloatVec3 expectedPivot = {0.5, 0.5, 0};
  XCTAssertEqual(layerInfo.pivotPoint, expectedPivot);

  // rotation is in radians.
  const diamond::engine::FloatVec3 expectedRotation = {0, 0, 0};
  XCTAssertEqual(layerInfo.rotation, expectedRotation);

  const diamond::engine::FloatVec3 expectedScale = FloatVec3Ones;
  XCTAssertEqual(layerInfo.scale, expectedScale);
}

- (void)testBoundingRectOfLayerParent
{
  const DEIdentifier Screen = DEIdentifierCreate();
  const DEIdentifier LayerA = DEIdentifierCreate();
  const DEIdentifier LayerB = DEIdentifierCreate();
  const DEIdentifier LayerC = DEIdentifierCreate();
  const DEIdentifier LayerD = DEIdentifierCreate();
  const DEIdentifier LayerE = DEIdentifierCreate();
  const DEIdentifier LayerF = DEIdentifierCreate();
  const DEIdentifier LayerG = DEIdentifierCreate();

  DTComposition c = DTComposition().child(DTScreen(Screen).child(
    DTGroup(LayerA)
      .position(DTAbsolute(42.00, 209.00))
      .size(DTSize(319.00, 273.00))
      .child(DTGroup(LayerB)
               .position(DTAbsolute(54.00, 55.00))
               .size(DTSize(190.00, 144.00))
               .child(DTGroup(LayerC)
                        .position(DTAbsolute(16.00, 23.00))
                        .size(DTSize(74.00, 64.00))
                        .mask(DTGroup(LayerD)
                                .position(DTAbsolute(2.00, 35.00))
                                .size(DTSize(74.00, 64.00))
                                .child(DTGroup(LayerE).position(DTAbsolute(46.00, 31.00)).size(DTSize(42.00, 39.00))))
                        .mask(DTRectangle(LayerF).position(DTAbsolute(0.00, 16.00)).size(DTSize(30.00, 30.00)))
                        .child(DTGroup(LayerG).position(DTAbsolute(37.00, 23.00)).size(DTSize(53.00, 49.00)))))));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);

  const auto parentRectOfLayerE = [testEditor.rendererInspector boundingRectOfLayerParent:LayerE loopIndex:0];
  const CGRect expectedParentRectOfLayerE = {{98, 299}, {74, 64}};
  XCTAssertTrue(CGRectEqualToRectWithTolerance(parentRectOfLayerE, expectedParentRectOfLayerE, tolerance));

  const auto parentRectOfLayerC = [testEditor.rendererInspector boundingRectOfLayerParent:LayerC loopIndex:0];
  const CGRect expectedParentRectOfLayerC = {{96, 264}, {190, 144}};
  XCTAssertTrue(CGRectEqualToRectWithTolerance(parentRectOfLayerC, expectedParentRectOfLayerC, tolerance));

  const auto parentRectOfLayerF = [testEditor.rendererInspector boundingRectOfLayerParent:LayerF loopIndex:0];
  const CGRect expectedParentRectOfLayerF = {{112, 287}, {74, 64}};
  XCTAssertTrue(CGRectEqualToRectWithTolerance(parentRectOfLayerF, expectedParentRectOfLayerF, tolerance));

  const auto parentRectOfScreen = [testEditor.rendererInspector boundingRectForLayerPatch:Screen loopIndex:0];
  const CGRect expectedParentRectOfScreen = {{0, 0}, {375, 667}};
  XCTAssertTrue(CGRectEqualToRectWithTolerance(parentRectOfScreen, expectedParentRectOfScreen, tolerance));
}

- (void)testLayerInfoWithUntransformedTextCapHeight
{
  const DEIdentifier textLabelID = DEIdentifierCreate();

  DTComposition c = DTComposition().child(
    DTScreen().child(DTGroup()
                       .position(DTAbsolute(60.00, 128.00))
                       .size(DTSize(250.00, 350.00))
                       .child(DTGroup()
                                .position(DTAbsolute(35.00, 56.00))
                                .size(DTSize(193.00, 218.00))
                                .child(DTGroup()
                                         .position(DTAbsolute(54.00, 80.00))
                                         .size(DTSize(118.00, 104.00))
                                         .child(DTGroup()
                                                  .position(DTAbsolute(15.00, 18.00))
                                                  .size(DTSize(DTAuto(75.00), DTAuto(9.86)))
                                                  .input(DELayerPortTag::LayoutWithCapHeightBaseline, Value(true))
                                                  .layout({.enable = true})
                                                  .child(DTText(textLabelID).text("Hello World")))))));

  NSError *error = nil;
  DETestEditor *testEditor = [DETestEditor editorFromTestComposition:c test:self error:&error];
  XCTAssertNil(error, @"error %@", error.description);

  DREditingLayerInfo *layerInfo = [testEditor layerInfoForEditingForLayerPatch:textLabelID loopIndex:0];

  FloatMat4 expectedTransform = FloatMat4Identity;
  expectedTransform.m[12] = 164;
  expectedTransform.m[13] = 277.8642578125;

  const auto transformsFromRoot = diamond::renderer::FloatMat4FromCATransform3D(layerInfo.transformsFromRoot);
  XCTAssertEqual(expectedTransform, transformsFromRoot);

  const CGRect expectedBoundingRectInRoot = {{164, 277.8642578125}, {75, 17}};
  XCTAssertTrue(CGRectEqualToRectWithTolerance(layerInfo.boundingRectInRoot, expectedBoundingRectInRoot, tolerance));

  const CGRect untransformedBoundingRectInRoot = {{164, 277.8642578125}, {75, 17}};
  XCTAssertTrue(CGRectEqualToRectWithTolerance(
    layerInfo.untransformedBoundingRectInRoot, untransformedBoundingRectInRoot, tolerance));

  const CGRect textBoundingRectInRoot = {{164, 282}, {75, 9.8642578125}};
  XCTAssertTrue(CGRectEqualToRectWithTolerance(layerInfo.textBoundingRectInRoot, textBoundingRectInRoot, tolerance));

  const CGRect parentBoundingRectInRoot = {{164, 282}, {75, 9.8642578125}};
  XCTAssertTrue(
    CGRectEqualToRectWithTolerance(layerInfo.parentBoundingRectInRoot, parentBoundingRectInRoot, tolerance));

  const diamond::engine::FloatVec3 expectedPosition = {0, -4.1357421875, 0};
  XCTAssertEqual(layerInfo.position, expectedPosition);

  const diamond::engine::Point expectedAnchor = {0, 0};
  XCTAssertEqual(layerInfo.anchorPoint, expectedAnchor);

  const diamond::engine::FloatVec3 expectedPivot = {0.5, 0.5, 0};
  XCTAssertEqual(layerInfo.pivotPoint, expectedPivot);

  // rotation is in radians.
  const diamond::engine::FloatVec3 expectedRotation = {0, 0, 0};
  XCTAssertEqual(layerInfo.rotation, expectedRotation);

  const diamond::engine::FloatVec3 expectedScale = FloatVec3Ones;
  XCTAssertEqual(layerInfo.scale, expectedScale);
}

@end
