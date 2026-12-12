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

#import <AppKit/AppKit.h>
#import <ViewUtils/DESpaceDraggingGestureRecognizer.h>

#pragma mark - Testing Category

@interface DESpaceDraggingGestureRecognizer (Testing)
- (void)setSpaceDown:(BOOL)spaceDown;
@end

#pragma mark - Testable Subclass

// clang-format off
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wfacebook-missing-designated-initializer-check"
@interface _DETestableSpaceDraggingGestureRecognizer : DESpaceDraggingGestureRecognizer
@property (nonatomic, readonly) NSMutableArray<NSNumber *> *stateChanges;
- (instancetype)initWithTarget:(id)target action:(SEL)action NS_DESIGNATED_INITIALIZER;
@end
#pragma clang diagnostic pop
// clang-format on

@implementation _DETestableSpaceDraggingGestureRecognizer {
  NSGestureRecognizerState _trackedState;
}

- (instancetype)initWithTarget:(id)target action:(SEL)action
{
  self = [super initWithTarget:target action:action];
  if (self) {
    _stateChanges = [NSMutableArray array];
    _trackedState = NSGestureRecognizerStatePossible;
  }
  return self;
}

- (void)setState:(NSGestureRecognizerState)state
{
  [_stateChanges addObject:@(state)];
  [super setState:state];
  // Only track non-Possible states to prevent NSGestureRecognizer's
  // internal state machine from resetting our tracked state.
  // The code under test never sets state to Possible directly.
  if (state != NSGestureRecognizerStatePossible) {
    _trackedState = state;
  }
}

- (NSGestureRecognizerState)state
{
  return _trackedState;
}

@end

#pragma mark - Gesture Target Helper

@interface _DEGestureTarget : NSObject
- (void)gestureAction:(id)sender;
@end

@implementation _DEGestureTarget

- (void)gestureAction:(id)sender
{
  // Target-action callback for gesture recognizer (no-op for tests)
}

@end

#pragma mark - Test Class

@interface DESpaceDraggingGestureRecognizerTests : XCTestCase
@end

@implementation DESpaceDraggingGestureRecognizerTests {
  _DETestableSpaceDraggingGestureRecognizer *_recognizer;
  NSView *_view;
  _DEGestureTarget *_target;
}

- (void)setUp
{
  [super setUp];
  _target = [[_DEGestureTarget alloc] init];
  _recognizer = [[_DETestableSpaceDraggingGestureRecognizer alloc] initWithTarget:_target
                                                                           action:@selector(gestureAction:)];
  _view = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 500, 500)];
  [_view addGestureRecognizer:_recognizer];
}

- (BOOL)recognizerDidReachState:(NSGestureRecognizerState)state
{
  return [_recognizer.stateChanges containsObject:@(state)];
}

- (void)tearDown
{
  [_view removeGestureRecognizer:_recognizer];
  _recognizer = nil;
  _view = nil;
  _target = nil;
  [super tearDown];
}

#pragma mark - Helper Methods

- (NSEvent *)mouseEventWithType:(NSEventType)type location:(NSPoint)location timestamp:(NSTimeInterval)timestamp
{
  NSEvent *event = [NSEvent mouseEventWithType:type
                                      location:location
                                 modifierFlags:0
                                     timestamp:timestamp
                                  windowNumber:0
                                       context:nil
                                   eventNumber:0
                                    clickCount:1
                                      pressure:1.0];
  NSAssert(event != nil, @"Failed to create NSEvent for test");
  return event;
}

#pragma mark - gestureCanBeRecognized Tests

- (void)testGestureCanBeRecognized_WhenSpaceNotDown_ReturnsFalse
{
  XCTAssertFalse([_recognizer gestureCanBeRecognized], @"Should return NO when space is not down");
}

- (void)testGestureCanBeRecognized_WhenSpaceDown_ReturnsTrue
{
  [_recognizer setSpaceDown:YES];
  XCTAssertTrue([_recognizer gestureCanBeRecognized], @"Should return YES when space is down");
}

- (void)testGestureCanBeRecognized_AfterSpaceReleased_ReturnsFalse
{
  [_recognizer setSpaceDown:YES];
  [_recognizer setSpaceDown:NO];
  XCTAssertFalse([_recognizer gestureCanBeRecognized], @"Should return NO after space released");
}

#pragma mark - mouseDown Tests

- (void)testMouseDown_WhenSpaceDownAndViewAttached_BeginsGesture
{
  [_recognizer setSpaceDown:YES];
  NSEvent *event = [self mouseEventWithType:NSEventTypeLeftMouseDown location:NSMakePoint(100, 100) timestamp:1.0];
  [_recognizer mouseDown:event];
  XCTAssertTrue([self recognizerDidReachState:NSGestureRecognizerStateBegan],
                @"Should begin gesture when space is down and view is attached");
}

- (void)testMouseDown_WhenSpaceNotDown_FailsGesture
{
  NSEvent *event = [self mouseEventWithType:NSEventTypeLeftMouseDown location:NSMakePoint(100, 100) timestamp:1.0];
  [_recognizer mouseDown:event];
  XCTAssertTrue([self recognizerDidReachState:NSGestureRecognizerStateFailed], @"Should fail when space is not down");
}

- (void)testMouseDown_WhenAlreadyFailed_DoesNotSetFailedAgain
{
  NSEvent *event1 = [self mouseEventWithType:NSEventTypeLeftMouseDown location:NSMakePoint(100, 100) timestamp:1.0];
  [_recognizer mouseDown:event1];
  XCTAssertTrue([self recognizerDidReachState:NSGestureRecognizerStateFailed],
                @"Should fail on first mouseDown without space");

  // Clear state changes to track only new transitions
  [_recognizer.stateChanges removeAllObjects];

  // Second mouseDown while already failed should not re-set Failed
  NSEvent *event2 = [self mouseEventWithType:NSEventTypeLeftMouseDown location:NSMakePoint(200, 200) timestamp:2.0];
  [_recognizer mouseDown:event2];
  XCTAssertFalse([self recognizerDidReachState:NSGestureRecognizerStateFailed],
                 @"Should not re-set Failed when already in Failed state");
}

- (void)testMouseDown_ResetsTranslation
{
  [_recognizer setSpaceDown:YES];
  NSEvent *event = [self mouseEventWithType:NSEventTypeLeftMouseDown location:NSMakePoint(100, 100) timestamp:1.0];
  [_recognizer mouseDown:event];
  XCTAssertTrue([self recognizerDidReachState:NSGestureRecognizerStateBegan], @"Should begin gesture");
  NSPoint translation = [_recognizer translationInView:_view];
  XCTAssertEqual(translation.x, 0.0, @"Translation x should be zero after mouseDown");
  XCTAssertEqual(translation.y, 0.0, @"Translation y should be zero after mouseDown");
}

#pragma mark - mouseDragged Tests

- (void)testMouseDragged_WhenGestureBegan_UpdatesTranslation
{
  [_recognizer setSpaceDown:YES];
  NSEvent *downEvent = [self mouseEventWithType:NSEventTypeLeftMouseDown location:NSMakePoint(100, 100) timestamp:1.0];
  [_recognizer mouseDown:downEvent];
  XCTAssertTrue([self recognizerDidReachState:NSGestureRecognizerStateBegan], @"Should begin gesture");
  NSEvent *dragEvent = [self mouseEventWithType:NSEventTypeLeftMouseDragged
                                       location:NSMakePoint(150, 120)
                                      timestamp:2.0];
  [_recognizer mouseDragged:dragEvent];
  XCTAssertTrue([self recognizerDidReachState:NSGestureRecognizerStateChanged], @"Should change state");
  NSPoint translation = [_recognizer translationInView:_view];
  XCTAssertEqualWithAccuracy(translation.x, 50.0, 0.001, @"Translation x should reflect drag delta");
  XCTAssertEqualWithAccuracy(translation.y, 20.0, 0.001, @"Translation y should reflect drag delta");
}

- (void)testMouseDragged_MultipleDrags_AccumulatesTranslation
{
  [_recognizer setSpaceDown:YES];
  NSEvent *downEvent = [self mouseEventWithType:NSEventTypeLeftMouseDown location:NSMakePoint(100, 100) timestamp:1.0];
  [_recognizer mouseDown:downEvent];
  XCTAssertTrue([self recognizerDidReachState:NSGestureRecognizerStateBegan], @"Should begin gesture");
  NSEvent *drag1 = [self mouseEventWithType:NSEventTypeLeftMouseDragged location:NSMakePoint(150, 120) timestamp:2.0];
  [_recognizer mouseDragged:drag1];
  NSEvent *drag2 = [self mouseEventWithType:NSEventTypeLeftMouseDragged location:NSMakePoint(200, 160) timestamp:3.0];
  [_recognizer mouseDragged:drag2];
  XCTAssertTrue([self recognizerDidReachState:NSGestureRecognizerStateChanged], @"Should change state");
  NSPoint translation = [_recognizer translationInView:_view];
  XCTAssertEqualWithAccuracy(translation.x, 100.0, 0.001, @"Translation x should accumulate across drags");
  XCTAssertEqualWithAccuracy(translation.y, 60.0, 0.001, @"Translation y should accumulate across drags");
}

- (void)testMouseDragged_ZeroDelta_DoesNotChangeState
{
  [_recognizer setSpaceDown:YES];
  NSEvent *downEvent = [self mouseEventWithType:NSEventTypeLeftMouseDown location:NSMakePoint(100, 100) timestamp:1.0];
  [_recognizer mouseDown:downEvent];
  XCTAssertTrue([self recognizerDidReachState:NSGestureRecognizerStateBegan], @"Should be in Began state");
  NSEvent *dragEvent = [self mouseEventWithType:NSEventTypeLeftMouseDragged
                                       location:NSMakePoint(100, 100)
                                      timestamp:2.0];
  [_recognizer mouseDragged:dragEvent];
  XCTAssertFalse([self recognizerDidReachState:NSGestureRecognizerStateChanged],
                 @"State should not change when drag delta is zero");
}

#pragma mark - mouseUp Tests

- (void)testMouseUp_WhenGestureBegan_EndsGesture
{
  [_recognizer setSpaceDown:YES];
  NSEvent *downEvent = [self mouseEventWithType:NSEventTypeLeftMouseDown location:NSMakePoint(100, 100) timestamp:1.0];
  [_recognizer mouseDown:downEvent];
  XCTAssertTrue([self recognizerDidReachState:NSGestureRecognizerStateBegan], @"Should begin gesture");
  NSEvent *upEvent = [self mouseEventWithType:NSEventTypeLeftMouseUp location:NSMakePoint(100, 100) timestamp:2.0];
  [_recognizer mouseUp:upEvent];
  XCTAssertTrue([self recognizerDidReachState:NSGestureRecognizerStateEnded],
                @"Should end gesture on mouseUp from Began state");
}

- (void)testMouseUp_WhenGestureChanged_EndsGesture
{
  [_recognizer setSpaceDown:YES];
  NSEvent *downEvent = [self mouseEventWithType:NSEventTypeLeftMouseDown location:NSMakePoint(100, 100) timestamp:1.0];
  [_recognizer mouseDown:downEvent];
  XCTAssertTrue([self recognizerDidReachState:NSGestureRecognizerStateBegan], @"Should begin gesture");
  NSEvent *dragEvent = [self mouseEventWithType:NSEventTypeLeftMouseDragged
                                       location:NSMakePoint(150, 120)
                                      timestamp:2.0];
  [_recognizer mouseDragged:dragEvent];
  XCTAssertTrue([self recognizerDidReachState:NSGestureRecognizerStateChanged], @"Should change state");
  NSEvent *upEvent = [self mouseEventWithType:NSEventTypeLeftMouseUp location:NSMakePoint(150, 120) timestamp:3.0];
  [_recognizer mouseUp:upEvent];
  XCTAssertTrue([self recognizerDidReachState:NSGestureRecognizerStateEnded],
                @"Should end gesture on mouseUp from Changed state");
}

- (void)testMouseUp_WhenGestureFailed_DoesNotEnd
{
  NSEvent *downEvent = [self mouseEventWithType:NSEventTypeLeftMouseDown location:NSMakePoint(100, 100) timestamp:1.0];
  [_recognizer mouseDown:downEvent];
  XCTAssertTrue([self recognizerDidReachState:NSGestureRecognizerStateFailed], @"Should be failed");
  NSEvent *upEvent = [self mouseEventWithType:NSEventTypeLeftMouseUp location:NSMakePoint(100, 100) timestamp:2.0];
  [_recognizer mouseUp:upEvent];
  XCTAssertFalse([self recognizerDidReachState:NSGestureRecognizerStateEnded], @"Should not transition to ended");
}

#pragma mark - Full Lifecycle Tests

- (void)testFullDragLifecycle_BeginsChangesAndEnds
{
  [_recognizer setSpaceDown:YES];
  NSEvent *downEvent = [self mouseEventWithType:NSEventTypeLeftMouseDown location:NSMakePoint(50, 50) timestamp:1.0];
  [_recognizer mouseDown:downEvent];
  XCTAssertTrue([self recognizerDidReachState:NSGestureRecognizerStateBegan], @"Should begin");

  NSEvent *drag1 = [self mouseEventWithType:NSEventTypeLeftMouseDragged location:NSMakePoint(80, 70) timestamp:2.0];
  [_recognizer mouseDragged:drag1];
  XCTAssertTrue([self recognizerDidReachState:NSGestureRecognizerStateChanged], @"Should change");

  NSEvent *drag2 = [self mouseEventWithType:NSEventTypeLeftMouseDragged location:NSMakePoint(120, 90) timestamp:3.0];
  [_recognizer mouseDragged:drag2];

  NSPoint translation = [_recognizer translationInView:_view];
  XCTAssertEqualWithAccuracy(translation.x, 70.0, 0.001, @"Total x translation should be 120-50=70");
  XCTAssertEqualWithAccuracy(translation.y, 40.0, 0.001, @"Total y translation should be 90-50=40");

  NSEvent *upEvent = [self mouseEventWithType:NSEventTypeLeftMouseUp location:NSMakePoint(120, 90) timestamp:4.0];
  [_recognizer mouseUp:upEvent];
  XCTAssertTrue([self recognizerDidReachState:NSGestureRecognizerStateEnded], @"Should end");
}

@end
