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

#import <Inspector/DEGradientBarView.h>
#import <Utils/DESafeAccess.h>
#import <diamond/foundation/types.h>

using namespace diamond::engine;

static const CGFloat kBarHeight = 16.0;
static const CGFloat kHorizontalPadding = 16.0;

#pragma mark - Test Delegate

@interface _DEGradientBarViewTestDelegate : NSObject <DEGradientBarViewDelegate>
@property (nonatomic, strong) DEGradientBarView *lastView;
@property (nonatomic, assign) NSUInteger lastClickIndex;
@property (nonatomic, assign) NSUInteger lastDragIndex;
@property (nonatomic, assign) CGFloat lastDragPosition;
@property (nonatomic, assign) CGFloat lastAddPosition;
@property (nonatomic, assign) NSUInteger clickCount;
@property (nonatomic, assign) NSUInteger dragCount;
@property (nonatomic, assign) NSUInteger addCount;
@end

@implementation _DEGradientBarViewTestDelegate

- (void)gradientBarView:(DEGradientBarView *)view didClickOnStopAtIndex:(NSUInteger)index
{
  self.lastView = view;
  self.lastClickIndex = index;
  self.clickCount++;
}

- (void)gradientBarView:(DEGradientBarView *)view didDragStopAtIndex:(NSUInteger)index toPosition:(CGFloat)position
{
  self.lastView = view;
  self.lastDragIndex = index;
  self.lastDragPosition = position;
  self.dragCount++;
}

- (void)gradientBarView:(DEGradientBarView *)view didAddStopAtPosition:(CGFloat)position
{
  self.lastView = view;
  self.lastAddPosition = position;
  self.addCount++;
}

@end

#pragma mark - Private Method Exposure

@interface DEGradientBarView (Testing)
- (CGFloat)xForStopPosition:(CGFloat)position;
- (CGFloat)stopPositionForX:(CGFloat)x;
- (NSInteger)stopIndexAtPoint:(NSPoint)point;
- (void)syncGradientLayer;
@end

#pragma mark - Test Class

@interface DEGradientBarViewTests : XCTestCase
@end

@implementation DEGradientBarViewTests {
  DEGradientBarView *_view;
  _DEGradientBarViewTestDelegate *_testDelegate;
  NSWindow *_window;
}

- (void)setUp
{
  [super setUp];
  _window = [[NSWindow alloc] initWithContentRect:NSMakeRect(0, 0, 200, 100)
                                        styleMask:NSWindowStyleMaskBorderless
                                          backing:NSBackingStoreBuffered
                                            defer:NO];
  _view = [[DEGradientBarView alloc] initWithFrame:NSMakeRect(0, 0, 200, 100)];
  [_window.contentView addSubview:_view];
  _view.frame = NSMakeRect(0, 0, 200, 100);
  [_view layout];
  _testDelegate = [_DEGradientBarViewTestDelegate new];
  _view.delegate = _testDelegate;
}

- (void)tearDown
{
  _view = nil;
  _testDelegate = nil;
  _window = nil;
  [super tearDown];
}

#pragma mark - Helpers

// Creates an NSEvent with the given view-space location.
// DEView is flipped (isFlipped=YES), so convertPoint:fromView:nil
// flips Y. We pre-flip here so the view receives the intended point.
- (NSEvent *)mouseEventWithType:(NSEventType)type viewLocation:(NSPoint)viewPoint
{
  NSPoint windowPoint = NSMakePoint(viewPoint.x, _view.bounds.size.height - viewPoint.y);
  NSEvent *event = [NSEvent mouseEventWithType:type
                                      location:windowPoint
                                 modifierFlags:0
                                     timestamp:0
                                  windowNumber:_window.windowNumber
                                       context:nil
                                   eventNumber:0
                                    clickCount:1
                                      pressure:1.0];
  NSAssert(event != nil, @"Failed to create NSEvent for test");
  return event;
}

- (GradientColor)gradientWithStopAtPosition:(CGFloat)position color:(Color)color
{
  std::vector<GradientStop> stops;
  GradientStop stop;
  stop.position = position;
  stop.color = color;
  stops.push_back(stop);
  return GradientColor(stops, GradientColorType::LINEAR);
}

- (GradientColor)gradientWithTwoStops
{
  std::vector<GradientStop> stops;
  GradientStop stop1;
  stop1.position = 0.0;
  stop1.color = {1.0, 0.0, 0.0, 1.0};
  stops.push_back(stop1);
  GradientStop stop2;
  stop2.position = 1.0;
  stop2.color = {0.0, 0.0, 1.0, 1.0};
  stops.push_back(stop2);
  return GradientColor(stops, GradientColorType::LINEAR);
}

#pragma mark - Initialization

- (void)testInitWithFrame_DefaultSelectedStopIndex
{
  XCTAssertEqual(_view.selectedStopIndex, 0u, @"Default selectedStopIndex should be 0");
}

#pragma mark - Layout

- (void)testLayout_SetsGradientLayerFrame
{
  CAGradientLayer *gradientLayer = DESafeCastToClass(_view.layer.sublayers.firstObject, CAGradientLayer);
  // effectiveWidth = 200 - 2*16 = 168, barY = 100 - 16 = 84
  CGRect expectedFrame = CGRectMake(kHorizontalPadding, 84.0, 168.0, kBarHeight);
  XCTAssertTrue(CGRectEqualToRect(gradientLayer.frame, expectedFrame),
                @"Gradient layer frame should be (16, 84, 168, 16) but got %@",
                NSStringFromRect(gradientLayer.frame));
}

#pragma mark - updateWithGradientColor

- (void)testUpdateWithGradientColor_EmptyStops_ClearsLayer
{
  GradientColor emptyGradient;
  [_view updateWithGradientColor:emptyGradient];

  CAGradientLayer *gradientLayer = DESafeCastToClass(_view.layer.sublayers.firstObject, CAGradientLayer);
  XCTAssertEqual(gradientLayer.colors.count, 0u, @"Empty gradient should clear colors");
  XCTAssertEqual(gradientLayer.locations.count, 0u, @"Empty gradient should clear locations");
}

- (void)testUpdateWithGradientColor_WithStops_SetsColorsAndLocations
{
  GradientColor gradient = [self gradientWithTwoStops];
  [_view updateWithGradientColor:gradient];

  CAGradientLayer *gradientLayer = DESafeCastToClass(_view.layer.sublayers.firstObject, CAGradientLayer);
  XCTAssertEqual(gradientLayer.colors.count, 2u, @"Should have 2 colors");
  XCTAssertEqual(gradientLayer.locations.count, 2u, @"Should have 2 locations");
  XCTAssertEqualWithAccuracy([gradientLayer.locations[0] doubleValue], 0.0, 0.001, @"First location should be 0.0");
  XCTAssertEqualWithAccuracy([gradientLayer.locations[1] doubleValue], 1.0, 0.001, @"Second location should be 1.0");
}

- (void)testUpdateWithGradientColor_SetsLayerTypeToAxial
{
  GradientColor gradient = [self gradientWithTwoStops];
  [_view updateWithGradientColor:gradient];

  CAGradientLayer *gradientLayer = DESafeCastToClass(_view.layer.sublayers.firstObject, CAGradientLayer);
  XCTAssertEqualObjects(gradientLayer.type, kCAGradientLayerAxial, @"Gradient layer type should be axial");
  XCTAssertTrue(CGPointEqualToPoint(gradientLayer.startPoint, CGPointMake(0, 0.5)), @"Start point should be (0, 0.5)");
  XCTAssertTrue(CGPointEqualToPoint(gradientLayer.endPoint, CGPointMake(1, 0.5)), @"End point should be (1, 0.5)");
}

#pragma mark - Coordinate Helpers

- (void)testXForStopPosition_ReturnsCorrectX
{
  // effectiveWidth = 200 - 2*16 = 168
  XCTAssertEqualWithAccuracy([_view xForStopPosition:0.0], 16.0, 0.001, @"Position 0.0 should map to x=16");
  XCTAssertEqualWithAccuracy([_view xForStopPosition:1.0], 184.0, 0.001, @"Position 1.0 should map to x=184");
  XCTAssertEqualWithAccuracy([_view xForStopPosition:0.5], 100.0, 0.001, @"Position 0.5 should map to x=100");
}

- (void)testStopPositionForX_ReturnsCorrectPosition
{
  XCTAssertEqualWithAccuracy([_view stopPositionForX:16.0], 0.0, 0.001, @"x=16 should map to position 0.0");
  XCTAssertEqualWithAccuracy([_view stopPositionForX:184.0], 1.0, 0.001, @"x=184 should map to position 1.0");
  XCTAssertEqualWithAccuracy([_view stopPositionForX:100.0], 0.5, 0.001, @"x=100 should map to position 0.5");
}

- (void)testStopPositionForX_ClampsToZero
{
  XCTAssertEqualWithAccuracy([_view stopPositionForX:0.0], 0.0, 0.001, @"x below padding should clamp to 0.0");
}

- (void)testStopPositionForX_ClampsToOne
{
  XCTAssertEqualWithAccuracy([_view stopPositionForX:300.0], 1.0, 0.001, @"x beyond width should clamp to 1.0");
}

#pragma mark - stopIndexAtPoint

- (void)testStopIndexAtPoint_NoStops_ReturnsNegativeOne
{
  NSInteger index = [_view stopIndexAtPoint:NSMakePoint(100, 50)];
  XCTAssertEqual(index, -1, @"No stops should return -1");
}

- (void)testStopIndexAtPoint_PointOnStop_ReturnsIndex
{
  GradientColor gradient = [self gradientWithStopAtPosition:0.5 color:{1, 0, 0, 1}];
  [_view updateWithGradientColor:gradient];

  // Stop at position 0.5 maps to x=100
  NSInteger index = [_view stopIndexAtPoint:NSMakePoint(100, 50)];
  XCTAssertEqual(index, 0, @"Point on stop should return stop index 0");
}

- (void)testStopIndexAtPoint_PointFarFromStop_ReturnsNegativeOne
{
  GradientColor gradient = [self gradientWithStopAtPosition:0.0 color:{1, 0, 0, 1}];
  [_view updateWithGradientColor:gradient];

  // Stop at position 0.0 maps to x=16, point at x=184 is far away
  NSInteger index = [_view stopIndexAtPoint:NSMakePoint(184, 50)];
  XCTAssertEqual(index, -1, @"Point far from stop should return -1");
}

- (void)testStopIndexAtPoint_PointBelowBar_ReturnsNegativeOne
{
  GradientColor gradient = [self gradientWithStopAtPosition:0.5 color:{1, 0, 0, 1}];
  [_view updateWithGradientColor:gradient];

  // barY = 84, kHandleBarOverlap = 10, kHitTestMargin = 4 => threshold = 98
  NSInteger index = [_view stopIndexAtPoint:NSMakePoint(100, 200)];
  XCTAssertEqual(index, -1, @"Point below bar threshold should return -1");
}

#pragma mark - Mouse Events

- (void)testMouseDown_OnStop_SelectsStopAndNotifiesDelegate
{
  GradientColor gradient = [self gradientWithTwoStops];
  [_view updateWithGradientColor:gradient];

  // First stop at position 0.0 maps to x=16
  NSEvent *event = [self mouseEventWithType:NSEventTypeLeftMouseDown viewLocation:NSMakePoint(16, 50)];
  [_view mouseDown:event];

  XCTAssertEqual(_view.selectedStopIndex, 0u, @"Should select stop at index 0");
  XCTAssertEqual(_testDelegate.clickCount, 1u, @"Delegate should be notified of click");
  XCTAssertEqual(_testDelegate.lastClickIndex, 0u, @"Delegate should receive index 0");
}

- (void)testMouseDown_OnBar_NotifiesAddStop
{
  // No stops set, so no stop will be hit. Point on bar area (y >= barY=84)
  NSEvent *event = [self mouseEventWithType:NSEventTypeLeftMouseDown viewLocation:NSMakePoint(100, 90)];
  [_view mouseDown:event];

  XCTAssertEqual(_testDelegate.addCount, 1u, @"Delegate should be notified of add stop");
  XCTAssertEqual(_testDelegate.clickCount, 0u, @"No click should be reported");
}

- (void)testMouseDown_Outside_DoesNotNotifyDelegate
{
  // Point far above bar and no stops
  NSEvent *event = [self mouseEventWithType:NSEventTypeLeftMouseDown viewLocation:NSMakePoint(100, 10)];
  [_view mouseDown:event];

  XCTAssertEqual(_testDelegate.clickCount, 0u, @"No click should be reported for outside point");
  XCTAssertEqual(_testDelegate.addCount, 0u, @"No add should be reported for outside point");
}

- (void)testMouseDragged_WhenDragging_NotifiesDelegate
{
  GradientColor gradient = [self gradientWithTwoStops];
  [_view updateWithGradientColor:gradient];

  // mouseDown on first stop to start dragging
  NSEvent *downEvent = [self mouseEventWithType:NSEventTypeLeftMouseDown viewLocation:NSMakePoint(16, 50)];
  [_view mouseDown:downEvent];
  XCTAssertEqual(_testDelegate.clickCount, 1u, @"Should register click first");

  // Now drag to a new position
  NSEvent *dragEvent = [self mouseEventWithType:NSEventTypeLeftMouseDragged viewLocation:NSMakePoint(100, 50)];
  [_view mouseDragged:dragEvent];

  XCTAssertEqual(_testDelegate.dragCount, 1u, @"Delegate should be notified of drag");
}

- (void)testMouseDragged_WhenNotDragging_DoesNotNotifyDelegate
{
  NSEvent *dragEvent = [self mouseEventWithType:NSEventTypeLeftMouseDragged viewLocation:NSMakePoint(100, 50)];
  [_view mouseDragged:dragEvent];

  XCTAssertEqual(_testDelegate.dragCount, 0u, @"No drag should be reported without prior mouseDown");
}

- (void)testMouseUp_ResetsDragState
{
  GradientColor gradient = [self gradientWithTwoStops];
  [_view updateWithGradientColor:gradient];

  // mouseDown to start drag
  NSEvent *downEvent = [self mouseEventWithType:NSEventTypeLeftMouseDown viewLocation:NSMakePoint(16, 50)];
  [_view mouseDown:downEvent];

  // mouseUp to end drag
  NSEvent *upEvent = [self mouseEventWithType:NSEventTypeLeftMouseUp viewLocation:NSMakePoint(16, 50)];
  [_view mouseUp:upEvent];

  // Now mouseDragged should not notify delegate
  NSEvent *dragEvent = [self mouseEventWithType:NSEventTypeLeftMouseDragged viewLocation:NSMakePoint(150, 50)];
  [_view mouseDragged:dragEvent];

  XCTAssertEqual(_testDelegate.dragCount, 0u, @"No drag should be reported after mouseUp resets drag state");
}

#pragma mark - Stop Selection

- (void)testMouseDown_OnSecondStop_SelectsSecondStop
{
  GradientColor gradient = [self gradientWithTwoStops];
  [_view updateWithGradientColor:gradient];

  // Second stop at position 1.0 maps to x=184
  NSEvent *event = [self mouseEventWithType:NSEventTypeLeftMouseDown viewLocation:NSMakePoint(184, 50)];
  [_view mouseDown:event];

  XCTAssertEqual(_view.selectedStopIndex, 1u, @"Should select stop at index 1");
  XCTAssertEqual(_testDelegate.clickCount, 1u, @"Delegate should be notified of click");
  XCTAssertEqual(_testDelegate.lastClickIndex, 1u, @"Delegate should receive index 1");
}

@end
