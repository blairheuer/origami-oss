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
#import <XCTest/XCTest.h>

#import <Inspector/DEColorPickerCommon.h>
#import <Inspector/DEColorSliderController.h>
#import <ViewUtils/DEColorSliderView.h>
#import <ViewUtils/DECustomBackgroundLayer.h>

#pragma mark - Mock Delegate

@interface _DEColorSliderTestDelegate : NSObject <DERGBAChange>
@property (nonatomic, assign) diamond::engine::hsva lastColor;
@property (nonatomic, assign) NSInteger colorChangedCallCount;
@end

@implementation _DEColorSliderTestDelegate

- (void)colorChanged:(diamond::engine::hsva)color
{
  _lastColor = color;
  _colorChangedCallCount++;
}

@end

#pragma mark - Private Interface Exposure

@interface DEColorSliderController (Testing) <DEColorSliderDelegate>
@end

#pragma mark - Test Class

@interface DEColorSliderControllerTests : XCTestCase
@end

@implementation DEColorSliderControllerTests {
  _DEColorSliderTestDelegate *_delegate;
}

- (void)setUp
{
  [super setUp];
  _delegate = [_DEColorSliderTestDelegate new];
}

- (void)tearDown
{
  _delegate = nil;
  [super tearDown];
}

#pragma mark - Hue Slider Behavior

- (void)testHueSlider_ValueChanged_UpdatesHueAndNotifiesDelegate
{
  DEColorSliderController *controller = [[DEColorSliderController alloc] initWithDelegate:_delegate
                                                                                     type:DEColorSliderTypeHue];
  diamond::engine::hsva initialColor = {0.2f, 0.5f, 0.8f, 1.0f};
  controller.color = initialColor;

  [controller valueChanged:[DEColorSliderView new] value:0.75f];

  XCTAssertEqual(_delegate.colorChangedCallCount, 1, @"Delegate should be notified exactly once");
  XCTAssertEqualWithAccuracy(_delegate.lastColor.h, 0.75f, 0.001f, @"Hue should be updated to new slider value");
  XCTAssertEqualWithAccuracy(_delegate.lastColor.s, 0.5f, 0.001f, @"Saturation should remain unchanged");
  XCTAssertEqualWithAccuracy(_delegate.lastColor.v, 0.8f, 0.001f, @"Brightness should remain unchanged");
  XCTAssertEqualWithAccuracy(_delegate.lastColor.a, 1.0f, 0.001f, @"Alpha should remain unchanged");
}

- (void)testHueSlider_ValueChangedAtMinBoundary_SetsHueToZero
{
  DEColorSliderController *controller = [[DEColorSliderController alloc] initWithDelegate:_delegate
                                                                                     type:DEColorSliderTypeHue];
  controller.color = {0.5f, 0.5f, 0.5f, 1.0f};

  [controller valueChanged:[DEColorSliderView new] value:0.0f];

  XCTAssertEqualWithAccuracy(_delegate.lastColor.h, 0.0f, 0.001f, @"Hue should accept minimum boundary value of 0.0");
}

- (void)testHueSlider_ValueChangedAtMaxBoundary_SetsHueToOne
{
  DEColorSliderController *controller = [[DEColorSliderController alloc] initWithDelegate:_delegate
                                                                                     type:DEColorSliderTypeHue];
  controller.color = {0.5f, 0.5f, 0.5f, 1.0f};

  [controller valueChanged:[DEColorSliderView new] value:1.0f];

  XCTAssertEqualWithAccuracy(_delegate.lastColor.h, 1.0f, 0.001f, @"Hue should accept maximum boundary value of 1.0");
}

- (void)testHueSlider_MultipleValueChanges_NotifiesDelegateEachTime
{
  DEColorSliderController *controller = [[DEColorSliderController alloc] initWithDelegate:_delegate
                                                                                     type:DEColorSliderTypeHue];
  controller.color = {0.1f, 0.5f, 0.8f, 1.0f};

  [controller valueChanged:[DEColorSliderView new] value:0.3f];
  [controller valueChanged:[DEColorSliderView new] value:0.6f];
  [controller valueChanged:[DEColorSliderView new] value:0.9f];

  XCTAssertEqual(_delegate.colorChangedCallCount, 3, @"Delegate should be notified for each slider movement");
  XCTAssertEqualWithAccuracy(_delegate.lastColor.h, 0.9f, 0.001f, @"Final hue should reflect most recent change");
}

- (void)testHueSlider_SetColorWithSameHue_PreservesUpdatedModel
{
  DEColorSliderController *controller = [[DEColorSliderController alloc] initWithDelegate:_delegate
                                                                                     type:DEColorSliderTypeHue];
  diamond::engine::hsva color1 = {0.5f, 0.8f, 0.9f, 1.0f};
  controller.color = color1;

  // Same hue but different saturation/value/alpha triggers early return that still updates model
  diamond::engine::hsva color2 = {0.5f, 0.3f, 0.4f, 0.7f};
  controller.color = color2;

  // Verify model was updated by triggering valueChanged and checking delegate receives correct s/v/a
  [controller valueChanged:[DEColorSliderView new] value:0.5f];

  XCTAssertEqualWithAccuracy(_delegate.lastColor.s, 0.3f, 0.001f, @"Saturation should reflect the updated model");
  XCTAssertEqualWithAccuracy(_delegate.lastColor.v, 0.4f, 0.001f, @"Value should reflect the updated model");
  XCTAssertEqualWithAccuracy(_delegate.lastColor.a, 0.7f, 0.001f, @"Alpha should reflect the updated model");
}

- (void)testHueSlider_SetColorWithDifferentHue_UpdatesModelForSubsequentCallback
{
  DEColorSliderController *controller = [[DEColorSliderController alloc] initWithDelegate:_delegate
                                                                                     type:DEColorSliderTypeHue];
  controller.color = {0.2f, 0.8f, 0.9f, 1.0f};
  controller.color = {0.7f, 0.6f, 0.5f, 0.9f};

  [controller valueChanged:[DEColorSliderView new] value:0.85f];

  XCTAssertEqualWithAccuracy(_delegate.lastColor.h, 0.85f, 0.001f, @"Hue should be the slider value");
  XCTAssertEqualWithAccuracy(_delegate.lastColor.s, 0.6f, 0.001f, @"Saturation should match the latest setColor");
  XCTAssertEqualWithAccuracy(_delegate.lastColor.v, 0.5f, 0.001f, @"Value should match the latest setColor");
  XCTAssertEqualWithAccuracy(_delegate.lastColor.a, 0.9f, 0.001f, @"Alpha should match the latest setColor");
}

#pragma mark - Alpha Slider Behavior

- (void)testAlphaSlider_ValueChanged_UpdatesAlphaAndNotifiesDelegate
{
  DEColorSliderController *controller = [[DEColorSliderController alloc] initWithDelegate:_delegate
                                                                                     type:DEColorSliderTypeAlpha];
  diamond::engine::hsva initialColor = {0.3f, 0.6f, 0.7f, 1.0f};
  controller.color = initialColor;

  [controller valueChanged:[DEColorSliderView new] value:0.4f];

  XCTAssertEqual(_delegate.colorChangedCallCount, 1, @"Delegate should be notified exactly once");
  XCTAssertEqualWithAccuracy(_delegate.lastColor.a, 0.4f, 0.001f, @"Alpha should be updated to slider value");
  XCTAssertEqualWithAccuracy(_delegate.lastColor.h, 0.3f, 0.001f, @"Hue should remain unchanged");
  XCTAssertEqualWithAccuracy(_delegate.lastColor.s, 0.6f, 0.001f, @"Saturation should remain unchanged");
  XCTAssertEqualWithAccuracy(_delegate.lastColor.v, 0.7f, 0.001f, @"Brightness should remain unchanged");
}

- (void)testAlphaSlider_ValueChangedToZero_SetsFullyTransparent
{
  DEColorSliderController *controller = [[DEColorSliderController alloc] initWithDelegate:_delegate
                                                                                     type:DEColorSliderTypeAlpha];
  controller.color = {0.5f, 1.0f, 1.0f, 1.0f};

  [controller valueChanged:[DEColorSliderView new] value:0.0f];

  XCTAssertEqualWithAccuracy(_delegate.lastColor.a, 0.0f, 0.001f, @"Alpha at 0 should represent fully transparent");
}

- (void)testAlphaSlider_ValueChangedToOne_SetsFullyOpaque
{
  DEColorSliderController *controller = [[DEColorSliderController alloc] initWithDelegate:_delegate
                                                                                     type:DEColorSliderTypeAlpha];
  controller.color = {0.5f, 1.0f, 1.0f, 0.2f};

  [controller valueChanged:[DEColorSliderView new] value:1.0f];

  XCTAssertEqualWithAccuracy(_delegate.lastColor.a, 1.0f, 0.001f, @"Alpha at 1 should represent fully opaque");
}

- (void)testAlphaSlider_SetColorWithSameHue_StillUpdatesForSlider
{
  DEColorSliderController *controller = [[DEColorSliderController alloc] initWithDelegate:_delegate
                                                                                     type:DEColorSliderTypeAlpha];
  controller.color = {0.3f, 0.6f, 0.7f, 0.5f};

  // For alpha type, same-hue optimization does NOT apply
  diamond::engine::hsva color2 = {0.3f, 0.6f, 0.7f, 0.8f};
  controller.color = color2;

  [controller valueChanged:[DEColorSliderView new] value:0.25f];

  XCTAssertEqualWithAccuracy(_delegate.lastColor.a, 0.25f, 0.001f, @"Alpha should reflect the slider value");
  XCTAssertEqualWithAccuracy(_delegate.lastColor.h, 0.3f, 0.001f, @"Hue should be preserved from model");
}

- (void)testAlphaSlider_MultipleValueChanges_AccumulatesCorrectly
{
  DEColorSliderController *controller = [[DEColorSliderController alloc] initWithDelegate:_delegate
                                                                                     type:DEColorSliderTypeAlpha];
  controller.color = {0.4f, 0.8f, 0.9f, 1.0f};

  [controller valueChanged:[DEColorSliderView new] value:0.7f];
  [controller valueChanged:[DEColorSliderView new] value:0.3f];

  XCTAssertEqual(_delegate.colorChangedCallCount, 2, @"Delegate should be notified for each alpha change");
  XCTAssertEqualWithAccuracy(_delegate.lastColor.a, 0.3f, 0.001f, @"Alpha should reflect the last slider value");
  XCTAssertEqualWithAccuracy(_delegate.lastColor.h, 0.4f, 0.001f, @"Hue should remain consistent across changes");
}

#pragma mark - Same Color Early Return

- (void)testSetColor_WhenIdenticalColor_DoesNotAffectSubsequentCallback
{
  DEColorSliderController *controller = [[DEColorSliderController alloc] initWithDelegate:_delegate
                                                                                     type:DEColorSliderTypeHue];
  diamond::engine::hsva color = {0.5f, 0.8f, 0.9f, 1.0f};
  controller.color = color;
  // Setting identical color should early return, model stays same
  controller.color = color;

  [controller valueChanged:[DEColorSliderView new] value:0.3f];

  // Verify the model remained intact after the early return
  XCTAssertEqualWithAccuracy(
    _delegate.lastColor.h, 0.3f, 0.001f, @"Hue should reflect slider value after early return path");
  XCTAssertEqualWithAccuracy(_delegate.lastColor.s, 0.8f, 0.001f, @"Saturation should be preserved from model");
  XCTAssertEqualWithAccuracy(_delegate.lastColor.v, 0.9f, 0.001f, @"Brightness should be preserved from model");
}

@end
