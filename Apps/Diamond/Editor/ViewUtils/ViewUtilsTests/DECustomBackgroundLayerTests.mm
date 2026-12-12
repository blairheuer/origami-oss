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

#import <QuartzCore/QuartzCore.h>
#import <XCTest/XCTest.h>

#import <AppKit/AppKit.h>
#import <Utils/DESafeAccess.h>
#import <ViewUtils/DECustomBackgroundLayer.h>

#pragma mark - Testing Category

@interface DECustomBackgroundLayer (Testing)
+ (NSArray<id> *)hueColors;
+ (NSColor *)customTransparentCheckerboardColor:(NSColor *)firstColor
                                    secondColor:(NSColor *)secondColor
                                    squareWidth:(CGFloat)width;
@end

#pragma mark - Test Class

@interface DECustomBackgroundLayerTests : XCTestCase
@end

@implementation DECustomBackgroundLayerTests

#pragma mark - saturationLuminanceGradient

- (void)testSaturationLuminanceGradient_ColorIsFullSaturationRed
{
  DECustomBackgroundLayer *bg = [DECustomBackgroundLayer saturationLuminanceGradient];
  NSColor *expected = [NSColor colorWithHue:0.0 saturation:1.0 brightness:1.0 alpha:1.0];
  // Compare in same color space
  NSColor *actualSRGB = [bg.color colorUsingColorSpace:[NSColorSpace sRGBColorSpace]];
  NSColor *expectedSRGB = [expected colorUsingColorSpace:[NSColorSpace sRGBColorSpace]];
  XCTAssertEqualWithAccuracy(actualSRGB.redComponent, expectedSRGB.redComponent, 0.01, @"Red component should match");
  XCTAssertEqualWithAccuracy(
    actualSRGB.greenComponent, expectedSRGB.greenComponent, 0.01, @"Green component should match");
  XCTAssertEqualWithAccuracy(
    actualSRGB.blueComponent, expectedSRGB.blueComponent, 0.01, @"Blue component should match");
}

#pragma mark - colorAlphaGradient

- (void)testColorAlphaGradient_GradientHasVisibleTransition
{
  // colorAlphaGradient should produce a gradient with a rotation transform,
  // unlike colorAlphaSolid which collapses start/end to the same point
  DECustomBackgroundLayer *bg = [DECustomBackgroundLayer colorAlphaGradient];
  CAGradientLayer *gradient = DESafeCastToClass(bg.layer.sublayers[0], CAGradientLayer);
  XCTAssertNotNil(gradient, @"colorAlphaGradient should have a gradient sublayer");
  // The gradient should have 2 color stops (primary color → transparent)
  XCTAssertEqual(gradient.colors.count, 2u, @"Gradient should have 2 color stops for the alpha transition");
  // Unlike colorAlphaSolid, the start and end points should differ (default gradient direction)
  // because the gradient effect is achieved via a rotation transform instead
  XCTAssertFalse(CGPointEqualToPoint(gradient.startPoint, gradient.endPoint),
                 @"colorAlphaGradient should have distinct start/end points (visible gradient)");
}

#pragma mark - colorAlphaSolid

- (void)testColorAlphaSolid_GradientHasNoVisibleGradientEffect
{
  // colorAlphaSolid differs from colorAlphaGradient by collapsing start/end points
  // to the same position, producing a solid fill rather than a gradient transition
  DECustomBackgroundLayer *bg = [DECustomBackgroundLayer colorAlphaSolid];
  CAGradientLayer *gradient = DESafeCastToClass(bg.layer.sublayers[0], CAGradientLayer);
  XCTAssertNotNil(gradient, @"colorAlphaSolid should have a gradient sublayer");
  XCTAssertTrue(CGPointEqualToPoint(gradient.startPoint, gradient.endPoint),
                @"Start and end points should be equal to produce a solid fill (no gradient)");
}

#pragma mark - hueGradient

- (void)testHueGradient_SublayerHas360Colors
{
  DECustomBackgroundLayer *bg = [DECustomBackgroundLayer hueGradient];
  CAGradientLayer *gradient = DESafeCastToClass(bg.layer.sublayers[0], CAGradientLayer);
  XCTAssertNotNil(gradient, @"hueGradient should have a gradient sublayer");
  XCTAssertEqual(gradient.colors.count, 360u, @"Hue gradient should contain 360 color stops (one per degree)");
}

#pragma mark - hueColors

- (void)testHueColors_Returns360Colors
{
  NSArray<id> *colors = [DECustomBackgroundLayer hueColors];
  XCTAssertEqual(colors.count, 360u, @"Should return exactly 360 hue colors");
}

- (void)testHueColors_FirstColorIsHighHue_LastColorIsLowHue
{
  NSArray<id> *colors = [DECustomBackgroundLayer hueColors];
  // Colors are generated from hue 359 down to 0, so first is hue=359/359≈1.0, last is hue=0
  CGColorRef firstColor = (__bridge CGColorRef)colors[0];
  CGColorRef lastColor = (__bridge CGColorRef)colors[359];

  // Both should be fully opaque
  XCTAssertEqualWithAccuracy(CGColorGetAlpha(firstColor), 1.0, 0.01, @"First hue color should be opaque");
  XCTAssertEqualWithAccuracy(CGColorGetAlpha(lastColor), 1.0, 0.01, @"Last hue color should be opaque");

  // First color (hue≈1.0) and last color (hue=0) should both be near red
  const CGFloat *firstComponents = CGColorGetComponents(firstColor);
  const CGFloat *lastComponents = CGColorGetComponents(lastColor);
  XCTAssertEqualWithAccuracy(firstComponents[0],
                             lastComponents[0],
                             0.05,
                             @"First and last hue colors should have similar red component (both near red)");
}

#pragma mark - setColor:

- (void)testSetColor_UpdatesColorProperty
{
  DECustomBackgroundLayer *bg = [DECustomBackgroundLayer saturationLuminanceGradient];
  NSColor *newColor = [NSColor blueColor];
  bg.color = newColor;

  NSColor *actualSRGB = [bg.color colorUsingColorSpace:[NSColorSpace sRGBColorSpace]];
  NSColor *expectedSRGB = [newColor colorUsingColorSpace:[NSColorSpace sRGBColorSpace]];
  XCTAssertEqualWithAccuracy(
    actualSRGB.blueComponent, expectedSRGB.blueComponent, 0.01, @"Color should be updated to blue");
  XCTAssertEqualWithAccuracy(
    actualSRGB.redComponent, expectedSRGB.redComponent, 0.01, @"Red component should match blue color");
}

- (void)testSetColor_UpdatesGradientLayerColors
{
  DECustomBackgroundLayer *bg = [DECustomBackgroundLayer saturationLuminanceGradient];
  NSColor *newColor = [NSColor greenColor];
  bg.color = newColor;

  CAGradientLayer *gradientLayer = DESafeCastToClass(bg.layer.sublayers[0], CAGradientLayer);
  XCTAssertNotNil(gradientLayer, @"saturationLuminanceGradient should have a gradient sublayer");
  NSArray *gradientColors = gradientLayer.colors;
  XCTAssertEqual(gradientColors.count, 2u, @"Gradient should still have 2 color stops after color change");

  // First color in gradient should be the new color
  CGColorRef firstGradientColor = (__bridge CGColorRef)gradientColors[0];
  NSColor *firstNSColor = [NSColor colorWithCGColor:firstGradientColor];
  NSColor *firstSRGB = [firstNSColor colorUsingColorSpace:[NSColorSpace sRGBColorSpace]];
  NSColor *greenSRGB = [newColor colorUsingColorSpace:[NSColorSpace sRGBColorSpace]];
  XCTAssertEqualWithAccuracy(
    firstSRGB.greenComponent, greenSRGB.greenComponent, 0.01, @"First gradient color should match the new green color");
}

#pragma mark - customTransparentCheckerboardColor

- (void)testCustomTransparentCheckerboardColor_DifferentWidthsProduceDifferentPatterns
{
  NSColor *small = [DECustomBackgroundLayer customTransparentCheckerboardColor:[NSColor whiteColor]
                                                                   secondColor:[NSColor blackColor]
                                                                   squareWidth:4.0];
  // Verify the result is a pattern color (not a solid color)
  XCTAssertEqual(small.type, NSColorTypePattern, @"Checkerboard should produce a pattern color");

  NSColor *large = [DECustomBackgroundLayer customTransparentCheckerboardColor:[NSColor whiteColor]
                                                                   secondColor:[NSColor blackColor]
                                                                   squareWidth:16.0];

  NSImage *smallPattern = [small patternImage];
  NSImage *largePattern = [large patternImage];

  XCTAssertEqualWithAccuracy(smallPattern.size.width, 8.0, 0.01, @"Small pattern width should be 2 * squareWidth = 8");
  XCTAssertEqualWithAccuracy(
    largePattern.size.width, 32.0, 0.01, @"Large pattern width should be 2 * squareWidth = 32");
  XCTAssertEqualWithAccuracy(
    smallPattern.size.height, 8.0, 0.01, @"Small pattern height should be 2 * squareWidth = 8");
  XCTAssertEqualWithAccuracy(
    largePattern.size.height, 32.0, 0.01, @"Large pattern height should be 2 * squareWidth = 32");
}

- (void)testSetColor_OnColorAlphaSolid_UpdatesGradientColors
{
  DECustomBackgroundLayer *bg = [DECustomBackgroundLayer colorAlphaSolid];
  NSColor *newColor = [NSColor purpleColor];
  bg.color = newColor;

  CAGradientLayer *gradient = DESafeCastToClass(bg.layer.sublayers[0], CAGradientLayer);
  XCTAssertNotNil(gradient, @"colorAlphaSolid should have a gradient sublayer");
  XCTAssertEqual(gradient.colors.count, 2u, @"Gradient should have 2 color stops");

  // Verify the first color in the gradient matches the new color
  CGColorRef firstColor = (__bridge CGColorRef)gradient.colors[0];
  NSColor *firstNSColor = [NSColor colorWithCGColor:firstColor];
  NSColor *firstSRGB = [firstNSColor colorUsingColorSpace:[NSColorSpace sRGBColorSpace]];
  NSColor *purpleSRGB = [newColor colorUsingColorSpace:[NSColorSpace sRGBColorSpace]];
  XCTAssertEqualWithAccuracy(
    firstSRGB.redComponent, purpleSRGB.redComponent, 0.01, @"Red component should match purple");
  XCTAssertEqualWithAccuracy(
    firstSRGB.blueComponent, purpleSRGB.blueComponent, 0.01, @"Blue component should match purple");
}

@end
