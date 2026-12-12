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

#import <OCMock/OCMock.h>
#import <QuartzCore/QuartzCore.h>
#import <XCTest/XCTest.h>

#import <Inspector/DEHairlineBorderView.h>

#pragma mark - Test Class

@interface DEHairlineBorderViewTests : XCTestCase
@end

@implementation DEHairlineBorderViewTests {
  DEHairlineBorderView *_view;
  NSWindow *_window;
}

- (void)setUp
{
  [super setUp];
  // Create a window so de_backingScaleFactor returns the window's scale
  _window = [[NSWindow alloc] initWithContentRect:NSMakeRect(0, 0, 100, 100)
                                        styleMask:NSWindowStyleMaskBorderless
                                          backing:NSBackingStoreBuffered
                                            defer:NO];
  _view = [[DEHairlineBorderView alloc] initWithFrame:NSMakeRect(0, 0, 50, 50)];
  _view.wantsLayer = YES;
  [_window.contentView addSubview:_view];
}

- (void)tearDown
{
  [_view removeFromSuperview];
  _view = nil;
  _window = nil;
  [super tearDown];
}

#pragma mark - updateLayer with borderColor

- (void)testUpdateLayer_WhenBorderColorSet_SetsLayerBorderColor
{
  NSColor *red = [NSColor redColor];
  _view.borderColor = red;

  [_view updateLayer];

  CGColorRef layerColor = _view.layer.borderColor;
  XCTAssertTrue(CGColorEqualToColor(layerColor, red.CGColor), @"Layer borderColor should match the set borderColor");
}

- (void)testUpdateLayer_WhenBorderColorNil_SetsBorderWidthToZero
{
  // First set a color so borderWidth is non-zero
  _view.borderColor = [NSColor blueColor];
  [_view updateLayer];
  XCTAssertGreaterThan(_view.layer.borderWidth, 0, @"Precondition: borderWidth should be > 0 with a color set");

  // Now clear the color
  _view.borderColor = nil;
  [_view updateLayer];

  XCTAssertEqual(_view.layer.borderWidth, 0, @"borderWidth should be 0 when borderColor is nil");
}

- (void)testUpdateLayer_WhenBorderColorSet_SetsBorderWidthToOneOverScale
{
  _view.borderColor = [NSColor greenColor];
  [_view updateLayer];

  // de_backingScaleFactor returns max(window.backingScaleFactor, 1.0)
  CGFloat expectedScale = MAX(_window.backingScaleFactor, 1.0);
  CGFloat expectedWidth = 1.0 / expectedScale;

  XCTAssertEqualWithAccuracy(
    _view.layer.borderWidth, expectedWidth, 0.001, @"borderWidth should be 1/scale when borderColor is set");
}

#pragma mark - updateLayer with cornerRadius

- (void)testUpdateLayer_SetsLayerCornerRadius
{
  _view.cornerRadius = 8.0;
  [_view updateLayer];

  XCTAssertEqualWithAccuracy(
    _view.layer.cornerRadius, 8.0, 0.001, @"Layer cornerRadius should match the set cornerRadius");
}

- (void)testUpdateLayer_WhenCornerRadiusZero_SetsLayerCornerRadiusToZero
{
  _view.cornerRadius = 5.0;
  [_view updateLayer];
  XCTAssertEqualWithAccuracy(_view.layer.cornerRadius, 5.0, 0.001, @"Precondition");

  _view.cornerRadius = 0.0;
  [_view updateLayer];

  XCTAssertEqualWithAccuracy(_view.layer.cornerRadius, 0.0, 0.001, @"Layer cornerRadius should be 0 when set to 0");
}

#pragma mark - setBorderColor setter behavior

- (void)testSetBorderColor_WithSameColor_DoesNotTriggerNeedsDisplay
{
  NSColor *color = [NSColor colorWithRed:0.3 green:0.6 blue:0.9 alpha:1.0];
  _view.borderColor = color;

  // Use a partial mock to verify setNeedsDisplay: is NOT called when setting the same value
  id partialMock = OCMPartialMock(_view);
  OCMReject([partialMock setNeedsDisplay:YES]);

  // Set the same color again — DSetterReturnIfEqualObjects should short-circuit
  _view.borderColor = [NSColor colorWithRed:0.3 green:0.6 blue:0.9 alpha:1.0];

  // If we reach here without OCMock raising, setNeedsDisplay: was not called
  [partialMock stopMocking];
}

- (void)testSetBorderColor_WithDifferentColor_TriggersNeedsDisplay
{
  _view.borderColor = [NSColor redColor];

  id partialMock = OCMPartialMock(_view);
  OCMExpect([partialMock setNeedsDisplay:YES]);

  _view.borderColor = [NSColor blueColor];

  OCMVerifyAll(partialMock);
  [partialMock stopMocking];
}

- (void)testSetBorderColor_FromNilToColor_TriggersNeedsDisplay
{
  _view.borderColor = nil;

  id partialMock = OCMPartialMock(_view);
  OCMExpect([partialMock setNeedsDisplay:YES]);

  _view.borderColor = [NSColor whiteColor];

  OCMVerifyAll(partialMock);
  [partialMock stopMocking];
}

#pragma mark - setCornerRadius setter behavior

- (void)testSetCornerRadius_WithSameValue_DoesNotTriggerNeedsDisplay
{
  _view.cornerRadius = 4.0;

  id partialMock = OCMPartialMock(_view);
  OCMReject([partialMock setNeedsDisplay:YES]);

  // Set the same value again — should short-circuit
  _view.cornerRadius = 4.0;

  [partialMock stopMocking];
}

- (void)testSetCornerRadius_WithDifferentValue_TriggersNeedsDisplay
{
  _view.cornerRadius = 4.0;

  id partialMock = OCMPartialMock(_view);
  OCMExpect([partialMock setNeedsDisplay:YES]);

  _view.cornerRadius = 8.0;

  OCMVerifyAll(partialMock);
  [partialMock stopMocking];
}

#pragma mark - updateLayer without window (scale fallback)

- (void)testUpdateLayer_WithoutWindow_UsesFallbackScale
{
  // Create a view NOT attached to a window
  DEHairlineBorderView *detachedView = [[DEHairlineBorderView alloc] initWithFrame:NSMakeRect(0, 0, 50, 50)];
  detachedView.wantsLayer = YES;
  detachedView.borderColor = [NSColor redColor];

  [detachedView updateLayer];

  // Without a window, de_backingScaleFactor returns max(0, 1.0) = 1.0
  // So borderWidth = 1 / 1.0 = 1.0
  XCTAssertEqualWithAccuracy(detachedView.layer.borderWidth,
                             1.0,
                             0.001,
                             @"borderWidth should be 1.0 when view has no window (fallback scale = 1.0)");
}

@end
