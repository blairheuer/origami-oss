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

#import <diamond/foundation/render_layer.h>

using namespace diamond::engine;

@interface RenderLayerOcclusionTests : XCTestCase
@end

@implementation RenderLayerOcclusionTests

#pragma mark - Basic Requirements

- (void)testDisabledLayerCannotOcclude {
  RenderLayer layer;
  layer.enable = false;
  layer.opacity = 1.0;
  layer.type = RenderLayerType::COLOR_FILL;

  XCTAssertFalse(
      layer.canOccludeLayersBehind(), @"Disabled layers should not occlude");
}

- (void)testTransparentLayerCannotOcclude {
  RenderLayer layer;
  layer.enable = true;
  layer.opacity = 0.5;
  layer.type = RenderLayerType::COLOR_FILL;

  XCTAssertFalse(
      layer.canOccludeLayersBehind(),
      @"Transparent layers (opacity < 1) should not occlude");
}

- (void)testLayerWithShadowCannotOcclude {
  RenderLayer layer;
  layer.enable = true;
  layer.opacity = 1.0;
  layer.type = RenderLayerType::COLOR_FILL;

  ShadowSettings shadow;
  shadow.color = GradientColor(Color(0.0, 0.0, 0.0, 1.0));
  shadow.opacity = 1.0;
  shadow.radius = 10.0;
  shadow.offset = {0, 0};
  layer.shadow = shadow;

  XCTAssertFalse(
      layer.canOccludeLayersBehind(),
      @"Layers with shadow should not occlude (shadow extends beyond bounds)");
}

- (void)testLayerWithBlurCannotOcclude {
  RenderLayer layer;
  layer.enable = true;
  layer.opacity = 1.0;
  layer.type = RenderLayerType::COLOR_FILL;

  BlurSettings blur;
  blur.radius = 10.0;
  layer.blur = blur;

  XCTAssertFalse(
      layer.canOccludeLayersBehind(), @"Layers with blur should not occlude");
}

#pragma mark - Layer Types

- (void)testColorFillWithOpaqueBackgroundCanOcclude {
  RenderLayer layer;
  layer.enable = true;
  layer.opacity = 1.0;
  layer.type = RenderLayerType::COLOR_FILL;
  layer.backgroundColor = GradientColor(Color(1.0, 0.0, 0.0, 1.0));

  XCTAssertTrue(
      layer.canOccludeLayersBehind(),
      @"COLOR_FILL with opaque background should occlude");
}

- (void)testColorFillWithTransparentBackgroundCannotOcclude {
  RenderLayer layer;
  layer.enable = true;
  layer.opacity = 1.0;
  layer.type = RenderLayerType::COLOR_FILL;
  layer.backgroundColor = GradientColor(Color(1.0, 0.0, 0.0, 0.5));

  XCTAssertFalse(
      layer.canOccludeLayersBehind(),
      @"COLOR_FILL with transparent background should not occlude");
}

- (void)testTextWithOpaqueBackgroundCanOcclude {
  RenderLayer layer;
  layer.enable = true;
  layer.opacity = 1.0;
  layer.type = RenderLayerType::TEXT;
  layer.backgroundColor = GradientColor(Color(1.0, 1.0, 1.0, 1.0));

  XCTAssertTrue(
      layer.canOccludeLayersBehind(),
      @"TEXT with opaque background should occlude");
}

- (void)testTextWithoutOpaqueBackgroundCannotOcclude {
  RenderLayer layer;
  layer.enable = true;
  layer.opacity = 1.0;
  layer.type = RenderLayerType::TEXT;

  XCTAssertFalse(
      layer.canOccludeLayersBehind(),
      @"TEXT without opaque background should not occlude");
}

- (void)testSceneGroupWithOpaqueBackgroundCanOcclude {
  RenderLayer layer;
  layer.enable = true;
  layer.opacity = 1.0;
  layer.type = RenderLayerType::SCENE_GROUP;
  layer.backgroundColor = GradientColor(Color(1.0, 1.0, 1.0, 1.0));

  XCTAssertTrue(
      layer.canOccludeLayersBehind(),
      @"SCENE_GROUP with opaque background should occlude");
}

- (void)testGradientWithOpaqueStopsCanOcclude {
  RenderLayer layer;
  layer.enable = true;
  layer.opacity = 1.0;
  layer.type = RenderLayerType::GRADIENT;

  GradientColor gradient;
  gradient.type = GradientColorType::LINEAR;
  gradient.gradientStops = {
      {.color = Color(1.0, 0.0, 0.0, 1.0), .position = 0.0},
      {.color = Color(0.0, 0.0, 1.0, 1.0), .position = 1.0},
  };

  GradientSettings gradientSettings;
  gradientSettings.gradient = gradient;
  layer.gradient = gradientSettings;

  XCTAssertTrue(
      layer.canOccludeLayersBehind(),
      @"GRADIENT with all opaque stops should occlude");
}

- (void)testGradientWithTransparentStopCannotOcclude {
  RenderLayer layer;
  layer.enable = true;
  layer.opacity = 1.0;
  layer.type = RenderLayerType::GRADIENT;

  GradientColor gradient;
  gradient.type = GradientColorType::LINEAR;
  gradient.gradientStops = {
      {.color = Color(1.0, 0.0, 0.0, 1.0), .position = 0.0},
      {.color = Color(0.0, 0.0, 1.0, 0.5), .position = 1.0},
  };

  GradientSettings gradientSettings;
  gradientSettings.gradient = gradient;
  layer.gradient = gradientSettings;

  XCTAssertFalse(
      layer.canOccludeLayersBehind(),
      @"GRADIENT with any transparent stop should not occlude");
}

#pragma mark - Shape Types

- (void)testRectangleShapeWithOpaqueBackgroundCanOcclude {
  RenderLayer layer;
  layer.enable = true;
  layer.opacity = 1.0;
  layer.type = RenderLayerType::STANDARD_SHAPE;
  layer.standardShape = StandardShape::RECTANGLE;
  layer.backgroundColor = GradientColor(Color(1.0, 0.0, 0.0, 1.0));

  XCTAssertTrue(
      layer.canOccludeLayersBehind(),
      @"STANDARD_SHAPE rectangle with opaque background should occlude");
}

- (void)testDefaultLayerTypeWithRectangleShapeCanOcclude {
  RenderLayer layer;
  layer.enable = true;
  layer.opacity = 1.0;
  layer.type = RenderLayerType::DEFAULT;
  layer.standardShape = StandardShape::RECTANGLE;
  layer.backgroundColor = GradientColor(Color(1.0, 0.0, 0.0, 1.0));

  XCTAssertTrue(
      layer.canOccludeLayersBehind(),
      @"DEFAULT type with rectangle shape and opaque background should occlude");
}

- (void)testShapeLayerTypeWithRectangleCanOcclude {
  RenderLayer layer;
  layer.enable = true;
  layer.opacity = 1.0;
  layer.type = RenderLayerType::SHAPE;
  layer.standardShape = StandardShape::RECTANGLE;
  layer.backgroundColor = GradientColor(Color(1.0, 0.0, 0.0, 1.0));

  XCTAssertTrue(
      layer.canOccludeLayersBehind(),
      @"SHAPE type with rectangle and opaque background should occlude");
}

#pragma mark - Media Types

- (void)testImageLayerWithOpaqueBackgroundCannotOcclude {
  RenderLayer layer;
  layer.enable = true;
  layer.opacity = 1.0;
  layer.type = RenderLayerType::IMAGE;
  layer.backgroundColor = GradientColor(Color(1.0, 0.0, 0.0, 1.0));

  XCTAssertFalse(
      layer.canOccludeLayersBehind(),
      @"IMAGE should not occlude even with opaque background (image may have transparency)");
}

- (void)testImageLayerWithoutBackgroundCannotOcclude {
  RenderLayer layer;
  layer.enable = true;
  layer.opacity = 1.0;
  layer.type = RenderLayerType::IMAGE;

  XCTAssertFalse(
      layer.canOccludeLayersBehind(),
      @"IMAGE without opaque background should not occlude (image may have transparency)");
}

- (void)testVideoLayerWithOpaqueBackgroundCannotOcclude {
  RenderLayer layer;
  layer.enable = true;
  layer.opacity = 1.0;
  layer.type = RenderLayerType::VIDEO;
  layer.backgroundColor = GradientColor(Color(1.0, 0.0, 0.0, 1.0));

  XCTAssertFalse(
      layer.canOccludeLayersBehind(),
      @"VIDEO should not occlude even with opaque background (video may have transparency)");
}

- (void)testVideoLayerWithoutBackgroundCannotOcclude {
  RenderLayer layer;
  layer.enable = true;
  layer.opacity = 1.0;
  layer.type = RenderLayerType::VIDEO;

  XCTAssertFalse(
      layer.canOccludeLayersBehind(),
      @"VIDEO without opaque background should not occlude");
}

- (void)testHLSLayerWithOpaqueBackgroundCannotOcclude {
  RenderLayer layer;
  layer.enable = true;
  layer.opacity = 1.0;
  layer.type = RenderLayerType::HLS;
  layer.backgroundColor = GradientColor(Color(1.0, 0.0, 0.0, 1.0));

  XCTAssertFalse(
      layer.canOccludeLayersBehind(),
      @"HLS should not occlude even with opaque background (media may have transparency)");
}

- (void)testHLSLayerWithoutBackgroundCannotOcclude {
  RenderLayer layer;
  layer.enable = true;
  layer.opacity = 1.0;
  layer.type = RenderLayerType::HLS;

  XCTAssertFalse(
      layer.canOccludeLayersBehind(),
      @"HLS without opaque background should not occlude");
}

#pragma mark - Non-Occluding Types

- (void)testSceneGroupWithoutBackgroundCannotOcclude {
  RenderLayer layer;
  layer.enable = true;
  layer.opacity = 1.0;
  layer.type = RenderLayerType::SCENE_GROUP;

  XCTAssertFalse(
      layer.canOccludeLayersBehind(),
      @"SCENE_GROUP without opaque background should not occlude");
}

- (void)testParticleCannotOcclude {
  RenderLayer layer;
  layer.enable = true;
  layer.opacity = 1.0;
  layer.type = RenderLayerType::PARTICLE;

  XCTAssertFalse(
      layer.canOccludeLayersBehind(), @"PARTICLE should not occlude");
}

- (void)testLottieCannotOcclude {
  RenderLayer layer;
  layer.enable = true;
  layer.opacity = 1.0;
  layer.type = RenderLayerType::LOTTIE;

  XCTAssertFalse(layer.canOccludeLayersBehind(), @"LOTTIE should not occlude");
}

- (void)testStaticMapCanOcclude {
  RenderLayer layer;
  layer.enable = true;
  layer.opacity = 1.0;
  layer.type = RenderLayerType::STATIC_MAP;

  XCTAssertTrue(
      layer.canOccludeLayersBehind(),
      @"STATIC_MAP is always opaque and should occlude");
}

- (void)testPrivateBlurCannotOcclude {
  RenderLayer layer;
  layer.enable = true;
  layer.opacity = 1.0;
  layer.type = RenderLayerType::PRIVATE_BLUR;

  XCTAssertFalse(
      layer.canOccludeLayersBehind(), @"PRIVATE_BLUR should not occlude");
}

- (void)testPrivateReflectiveLayerCannotOcclude {
  RenderLayer layer;
  layer.enable = true;
  layer.opacity = 1.0;
  layer.type = RenderLayerType::PRIVATE_REFLECTIVE_LAYER;

  XCTAssertFalse(
      layer.canOccludeLayersBehind(),
      @"PRIVATE_REFLECTIVE_LAYER should not occlude");
}

- (void)testCloneLayerCannotOcclude {
  RenderLayer layer;
  layer.enable = true;
  layer.opacity = 1.0;
  layer.type = RenderLayerType::CLONE_LAYER;

  XCTAssertFalse(layer.canOccludeLayersBehind(), @"CLONE should not occlude");
}

- (void)testPrivateReflectiveContainerCannotOcclude {
  RenderLayer layer;
  layer.enable = true;
  layer.opacity = 1.0;
  layer.type = RenderLayerType::PRIVATE_REFLECTIVE_CONTAINER;

  XCTAssertFalse(
      layer.canOccludeLayersBehind(),
      @"PRIVATE_REFLECTIVE_CONTAINER should not occlude");
}

- (void)testPrivateReflectiveElementCannotOcclude {
  RenderLayer layer;
  layer.enable = true;
  layer.opacity = 1.0;
  layer.type = RenderLayerType::PRIVATE_REFLECTIVE_ELEMENT;

  XCTAssertFalse(
      layer.canOccludeLayersBehind(),
      @"PRIVATE_REFLECTIVE_ELEMENT should not occlude");
}

- (void)testKeyframesCannotOcclude {
  RenderLayer layer;
  layer.enable = true;
  layer.opacity = 1.0;
  layer.type = RenderLayerType::KEYFRAMES;

  XCTAssertFalse(
      layer.canOccludeLayersBehind(), @"KEYFRAMES should not occlude");
}

- (void)testKeyframes1CannotOcclude {
  RenderLayer layer;
  layer.enable = true;
  layer.opacity = 1.0;
  layer.type = RenderLayerType::KEYFRAMES1;

  XCTAssertFalse(
      layer.canOccludeLayersBehind(), @"KEYFRAMES1 should not occlude");
}

- (void)testModelCannotOcclude {
  RenderLayer layer;
  layer.enable = true;
  layer.opacity = 1.0;
  layer.type = RenderLayerType::MODEL;

  XCTAssertFalse(layer.canOccludeLayersBehind(), @"MODEL should not occlude");
}

- (void)testIllustrationCannotOcclude {
  RenderLayer layer;
  layer.enable = true;
  layer.opacity = 1.0;
  layer.type = RenderLayerType::ILLUSTRATION;

  XCTAssertFalse(
      layer.canOccludeLayersBehind(), @"ILLUSTRATION should not occlude");
}

- (void)testShaderCannotOcclude {
  RenderLayer layer;
  layer.enable = true;
  layer.opacity = 1.0;
  layer.type = RenderLayerType::SHADER;

  XCTAssertFalse(layer.canOccludeLayersBehind(), @"SHADER should not occlude");
}

#pragma mark - Edge Cases

- (void)testLayerWithZeroOpacityShadowCanOcclude {
  RenderLayer layer;
  layer.enable = true;
  layer.opacity = 1.0;
  layer.type = RenderLayerType::COLOR_FILL;
  layer.backgroundColor = GradientColor(Color(1.0, 0.0, 0.0, 1.0));

  ShadowSettings shadow;
  shadow.color = GradientColor(Color(0.0, 0.0, 0.0, 0.0));
  shadow.opacity = 0.0;
  shadow.radius = 10.0;
  shadow.offset = {0, 0};
  layer.shadow = shadow;

  XCTAssertTrue(
      layer.canOccludeLayersBehind(),
      @"Layer with zero opacity shadow should still occlude");
}

- (void)testFullyOpaqueLayerCanOcclude {
  RenderLayer layer;
  layer.enable = true;
  layer.opacity = 1.0;
  layer.type = RenderLayerType::COLOR_FILL;
  layer.backgroundColor = GradientColor(Color(0.5, 0.5, 0.5, 1.0));

  XCTAssertTrue(
      layer.canOccludeLayersBehind(),
      @"Fully opaque layer should occlude regardless of color");
}

- (void)testLayerWithCornerRadiusCanOcclude {
  RenderLayer layer;
  layer.enable = true;
  layer.opacity = 1.0;
  layer.type = RenderLayerType::COLOR_FILL;
  layer.backgroundColor = GradientColor(Color(1.0, 0.0, 0.0, 1.0));
  layer.cornerRadius = {10.0, 10.0, 10.0, 10.0};

  XCTAssertTrue(
      layer.canOccludeLayersBehind(),
      @"Layers with corner radius can now occlude using inscribed bounds");
}

- (void)testLayerWithAsymmetricCornerRadiusCanOcclude {
  RenderLayer layer;
  layer.enable = true;
  layer.opacity = 1.0;
  layer.type = RenderLayerType::COLOR_FILL;
  layer.backgroundColor = GradientColor(Color(1.0, 0.0, 0.0, 1.0));
  // Only top-left corner rounded
  layer.cornerRadius = {20.0, 0.0, 0.0, 0.0};

  XCTAssertTrue(
      layer.canOccludeLayersBehind(),
      @"Layers with asymmetric corner radius can occlude using inscribed bounds");
}

- (void)testLayerWithZeroCornerRadiusCanOcclude {
  RenderLayer layer;
  layer.enable = true;
  layer.opacity = 1.0;
  layer.type = RenderLayerType::COLOR_FILL;
  layer.backgroundColor = GradientColor(Color(1.0, 0.0, 0.0, 1.0));
  layer.cornerRadius = {0.0, 0.0, 0.0, 0.0};

  XCTAssertTrue(
      layer.canOccludeLayersBehind(),
      @"Layer with zero corner radius should occlude");
}

@end
