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
#import <ViewUtils/DECircleView.h>
#import <ViewUtils/DEControlState.h>
#import <ViewUtils/NSView+BackingScaleFactor.h>

#pragma mark - Test Class

@interface DECircleViewTests : XCTestCase
@end

@implementation DECircleViewTests {
  DECircleView *_circleView;
}

- (void)setUp
{
  [super setUp];
  _circleView = [[DECircleView alloc] initWithFrame:CGRectMake(0, 0, 100, 100)];
}

- (void)tearDown
{
  _circleView = nil;
  [super tearDown];
}

#pragma mark - Helpers

- (CAShapeLayer *)_findShapeLayer
{
  for (CALayer *sublayer in _circleView.layer.sublayers) {
    CAShapeLayer *shapeLayer = DESafeCastToClass(sublayer, CAShapeLayer);
    if (shapeLayer) {
      return shapeLayer;
    }
  }
  return nil;
}

- (void)_assertCGColor:(CGColorRef)actual matchesNSColor:(NSColor *)expected message:(NSString *)message
{
  XCTAssertNotNil((__bridge id)actual, @"%@: CGColor should not be nil", message);
  NSColor *actualNS = [NSColor colorWithCGColor:actual];
  NSColor *actualSRGB = [actualNS colorUsingColorSpace:[NSColorSpace sRGBColorSpace]];
  NSColor *expectedSRGB = [expected colorUsingColorSpace:[NSColorSpace sRGBColorSpace]];
  XCTAssertEqualWithAccuracy(actualSRGB.redComponent, expectedSRGB.redComponent, 0.01, @"%@: red", message);
  XCTAssertEqualWithAccuracy(actualSRGB.greenComponent, expectedSRGB.greenComponent, 0.01, @"%@: green", message);
  XCTAssertEqualWithAccuracy(actualSRGB.blueComponent, expectedSRGB.blueComponent, 0.01, @"%@: blue", message);
}

#pragma mark - Layout

- (void)testLayout_SetsCircleLayerPathToNonEmptyEllipse
{
  [_circleView layout];

  CAShapeLayer *shapeLayer = [self _findShapeLayer];
  XCTAssertNotNil((__bridge id)shapeLayer.path, @"Shape layer should have a path after layout");

  // Verify the path is non-empty (has a real bounding box)
  CGRect pathBounds = CGPathGetBoundingBox(shapeLayer.path);
  XCTAssertGreaterThan(pathBounds.size.width, 0, @"Path should have non-zero width");
  XCTAssertGreaterThan(pathBounds.size.height, 0, @"Path should have non-zero height");
}

- (void)testLayout_CircleLayerBoundsMatchViewBoundsWithInset
{
  _circleView.frame = CGRectMake(0, 0, 80, 80);
  [_circleView layout];

  CAShapeLayer *shapeLayer = [self _findShapeLayer];

  XCTAssertNotNil(shapeLayer, @"Shape layer should exist");
  // The bounds should be inset by 1/backingScaleFactor from the view bounds
  CGFloat scaleFactor = _circleView.de_backingScaleFactor;
  CGFloat inset = 1.0 / scaleFactor;
  CGRect expectedBounds = CGRectInset(_circleView.bounds, inset, inset);

  XCTAssertEqualWithAccuracy(
    shapeLayer.bounds.size.width, expectedBounds.size.width, 0.01, @"Shape layer width should match inset bounds");
  XCTAssertEqualWithAccuracy(
    shapeLayer.bounds.size.height, expectedBounds.size.height, 0.01, @"Shape layer height should match inset bounds");
}

- (void)testLayout_CircleLayerPositionIsCenterOfInsetBounds
{
  _circleView.frame = CGRectMake(0, 0, 60, 60);
  [_circleView layout];

  CAShapeLayer *shapeLayer = [self _findShapeLayer];

  XCTAssertNotNil(shapeLayer, @"Shape layer should exist");
  CGFloat scaleFactor = _circleView.de_backingScaleFactor;
  CGFloat inset = 1.0 / scaleFactor;
  CGRect insetBounds = CGRectInset(_circleView.bounds, inset, inset);
  CGFloat expectedX = CGRectGetMidX(insetBounds);
  CGFloat expectedY = CGRectGetMidY(insetBounds);

  XCTAssertEqualWithAccuracy(
    shapeLayer.position.x, expectedX, 0.01, @"Shape layer X position should be at center of inset bounds");
  XCTAssertEqualWithAccuracy(
    shapeLayer.position.y, expectedY, 0.01, @"Shape layer Y position should be at center of inset bounds");
}

#pragma mark - UpdateLayer

- (void)testUpdateLayer_SetsCircleLayerLineWidth
{
  [_circleView updateLayer];

  CAShapeLayer *shapeLayer = [self _findShapeLayer];

  XCTAssertNotNil(shapeLayer, @"Shape layer should exist");
  CGFloat expectedLineWidth = 1.0 / _circleView.de_backingScaleFactor;
  XCTAssertEqualWithAccuracy(
    shapeLayer.lineWidth, expectedLineWidth, 0.001, @"Line width should be 1/backingScaleFactor");
}

- (void)testUpdateLayer_PropagatesBackgroundColorToShapeLayerFillColor
{
  NSColor *expectedColor = [NSColor redColor];
  [_circleView setBackgroundColor:expectedColor forState:DEControlStateNormal];

  [_circleView updateLayer];

  CAShapeLayer *shapeLayer = [self _findShapeLayer];
  [self _assertCGColor:shapeLayer.fillColor
        matchesNSColor:expectedColor
               message:@"Fill color should match background color"];
}

- (void)testUpdateLayer_PropagatesBorderColorToShapeLayerStrokeColor
{
  NSColor *expectedColor = [NSColor blueColor];
  [_circleView setBorderColor:expectedColor forState:DEControlStateNormal];

  [_circleView updateLayer];

  CAShapeLayer *shapeLayer = [self _findShapeLayer];
  [self _assertCGColor:shapeLayer.strokeColor
        matchesNSColor:expectedColor
               message:@"Stroke color should match border color"];
}

- (void)testUpdateLayer_WhenBackgroundColorChanges_UpdatesFillColor
{
  [_circleView setBackgroundColor:[NSColor redColor] forState:DEControlStateNormal];
  [_circleView updateLayer];

  NSColor *newColor = [NSColor greenColor];
  [_circleView setBackgroundColor:newColor forState:DEControlStateNormal];
  [_circleView updateLayer];

  CAShapeLayer *shapeLayer = [self _findShapeLayer];
  [self _assertCGColor:shapeLayer.fillColor
        matchesNSColor:newColor
               message:@"Fill color should update when background color changes"];
}

#pragma mark - updateLayer — State-Dependent Color Rendering

- (void)testUpdateLayer_WhenHighlighted_UsesHighlightedStateBackgroundColor
{
  NSColor *normalBg = [NSColor redColor];
  NSColor *highlightedBg = [NSColor blueColor];
  [_circleView setBackgroundColor:normalBg forState:DEControlStateNormal];
  [_circleView setBackgroundColor:highlightedBg forState:DEControlStateHighlighted];

  _circleView.highlighted = YES;
  [_circleView updateLayer];

  CAShapeLayer *shapeLayer = [self _findShapeLayer];
  [self _assertCGColor:shapeLayer.fillColor
        matchesNSColor:highlightedBg
               message:@"Highlighted state should use highlighted background color"];
}

#pragma mark - layout — Frame Change

- (void)testLayout_WhenFrameChanges_UpdatesShapeLayerGeometry
{
  [_circleView layout];
  CAShapeLayer *shapeLayer = [self _findShapeLayer];
  CGFloat initialWidth = shapeLayer.bounds.size.width;

  _circleView.frame = CGRectMake(0, 0, 200, 200);
  [_circleView layout];

  XCTAssertGreaterThan(
    shapeLayer.bounds.size.width, initialWidth, @"Shape layer should grow when view frame increases");
  CGFloat inset = 1.0 / _circleView.de_backingScaleFactor;
  CGRect expectedBounds = CGRectInset(_circleView.bounds, inset, inset);
  XCTAssertEqualWithAccuracy(
    shapeLayer.bounds.size.width, expectedBounds.size.width, 0.01, @"Width should match new inset bounds");
}

@end
