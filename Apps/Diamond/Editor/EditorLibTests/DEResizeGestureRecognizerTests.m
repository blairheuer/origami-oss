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

#import <EditorLib/DELayerResizeGestureRecognizer.h>

@interface DEResizeGestureRecognizerTests : XCTestCase

@end

@implementation DEResizeGestureRecognizerTests

- (void)testCurrentFrameIsEqualToInitialFrameByDefault
{
  CGRect frame = CGRectMake(100, 100, 500, 500);
  DELayerResizeGestureRecognizer *gr = [self recognizerWithDirection:CGPointMake(1, 1) initialFrame:frame];
  XCTAssertTrue(CGRectEqualToRect(gr.currentFrame, frame));
}

#pragma mark - Width/Height Resizing Tests

- (void)testResizingFromBottomRight
{
  CGRect frame = CGRectMake(100, 100, 500, 500);
  DELayerResizeGestureRecognizer *gr = [self recognizerWithDirection:CGPointMake(1, 1) initialFrame:frame];
  [self assertFrameOfGesture:gr
                initialFrame:frame
         afterMouseDraggedBy:CGSizeMake(100, 100)
                      equals:CGRectMake(100, 0, 600, 600)];
}

- (void)testResizingFromBottomLeft
{
  CGRect frame = CGRectMake(100, 100, 500, 500);
  DELayerResizeGestureRecognizer *gr = [self recognizerWithDirection:CGPointMake(-1, 1) initialFrame:frame];
  [self assertFrameOfGesture:gr
                initialFrame:frame
         afterMouseDraggedBy:CGSizeMake(-100, 100)
                      equals:CGRectMake(0, 0, 600, 600)];
}

- (void)testResizingFromTopLeft
{
  CGRect frame = CGRectMake(100, 100, 500, 500);
  DELayerResizeGestureRecognizer *gr = [self recognizerWithDirection:CGPointMake(-1, -1) initialFrame:frame];
  [self assertFrameOfGesture:gr
                initialFrame:frame
         afterMouseDraggedBy:CGSizeMake(-100, -100)
                      equals:CGRectMake(0, 100, 600, 600)];
}

- (void)testResizingFromTopRight
{
  CGRect frame = CGRectMake(100, 100, 500, 500);
  DELayerResizeGestureRecognizer *gr = [self recognizerWithDirection:CGPointMake(1, -1) initialFrame:frame];
  [self assertFrameOfGesture:gr
                initialFrame:frame
         afterMouseDraggedBy:CGSizeMake(100, -100)
                      equals:CGRectMake(100, 100, 600, 600)];
}

#pragma mark - Width Only Resizing Tests

- (void)testResizingFromMiddleLeft
{
  CGRect frame = CGRectMake(100, 100, 500, 500);
  DELayerResizeGestureRecognizer *gr = [self recognizerWithDirection:CGPointMake(-1, 0) initialFrame:frame];
  [self assertFrameOfGesture:gr
                initialFrame:frame
         afterMouseDraggedBy:CGSizeMake(-100, 100)
                      equals:CGRectMake(0, 100, 600, 500)];
}

- (void)testResizingFromMiddleRight
{
  CGRect frame = CGRectMake(100, 100, 500, 500);
  DELayerResizeGestureRecognizer *gr = [self recognizerWithDirection:CGPointMake(1, 0) initialFrame:frame];
  [self assertFrameOfGesture:gr
                initialFrame:frame
         afterMouseDraggedBy:CGSizeMake(100, 100)
                      equals:CGRectMake(100, 100, 600, 500)];
}

#pragma mark - Height Only Resizing Tests

- (void)testResizingFromMiddleTop
{
  CGRect frame = CGRectMake(100, 100, 500, 500);
  DELayerResizeGestureRecognizer *gr = [self recognizerWithDirection:CGPointMake(0, -1) initialFrame:frame];
  [self assertFrameOfGesture:gr
                initialFrame:frame
         afterMouseDraggedBy:CGSizeMake(-100, -100)
                      equals:CGRectMake(100, 100, 500, 600)];
}

- (void)testResizingFromMiddleBottom
{
  CGRect frame = CGRectMake(100, 100, 500, 500);
  DELayerResizeGestureRecognizer *gr = [self recognizerWithDirection:CGPointMake(0, 1) initialFrame:frame];
  [self assertFrameOfGesture:gr
                initialFrame:frame
         afterMouseDraggedBy:CGSizeMake(-100, 100)
                      equals:CGRectMake(100, 0, 500, 600)];
}

#pragma mark - Negative Size Tests

- (void)testResizingFromBottomRightToNegativeSize
{
  CGRect frame = CGRectMake(200, 200, 100, 100);
  DELayerResizeGestureRecognizer *gr = [self recognizerWithDirection:CGPointMake(1, 1) initialFrame:frame];
  [self assertFrameOfGesture:gr
                initialFrame:frame
         afterMouseDraggedBy:CGSizeMake(-200, -200)
                      equals:CGRectMake(100, 300, 100, 100)];
}

#pragma mark - Aspect Ratio Resizing Tests

- (void)testAspectResizingFromBottomRight
{
  CGRect frame = CGRectMake(100, 100, 500, 500);
  DELayerResizeGestureRecognizer *gr = [self recognizerWithDirection:CGPointMake(1, 1) initialFrame:frame];
  [self assertAspectRatioFrameOfGesture:gr
                           initialFrame:frame
                    afterMouseDraggedBy:CGSizeMake(100, 300)
                                 equals:CGRectMake(100, 0, 600, 600)];
}

#pragma mark - Test Helpers

- (void)assertFrameOfGesture:(DELayerResizeGestureRecognizer *)gr
                initialFrame:(CGRect)frame
         afterMouseDraggedBy:(CGSize)offset
                      equals:(CGRect)expectedFrame
{
  // Convert to window coordinates
  offset.height = -offset.height;
  const CGPoint initialPoint = CGPointMake(NSMaxX(frame), NSMaxY(frame));
  [gr mouseDown:[self mouseEventWithType:NSEventTypeLeftMouseDown point:initialPoint]];
  [gr
    mouseDragged:[self mouseEventWithType:NSEventTypeLeftMouseDragged
                                    point:CGPointMake(initialPoint.x + offset.width, initialPoint.y + offset.height)]];
  XCTAssertTrue(CGRectEqualToRect(gr.currentFrame, expectedFrame));
}

- (void)assertAspectRatioFrameOfGesture:(DELayerResizeGestureRecognizer *)gr
                           initialFrame:(CGRect)frame
                    afterMouseDraggedBy:(CGSize)offset
                                 equals:(CGRect)expectedFrame
{
  // Convert to window coordinates
  offset.height = -offset.height;
  const CGPoint initialPoint = CGPointMake(NSMaxX(frame), NSMaxY(frame));
  [gr mouseDown:[self mouseEventWithType:NSEventTypeLeftMouseDown point:initialPoint]];
  [gr
    mouseDragged:[self mouseEventWithType:NSEventTypeLeftMouseDragged
                                    point:CGPointMake(initialPoint.x + offset.width, initialPoint.y + offset.height)]];
  XCTAssertTrue(CGRectEqualToRect(gr.currentAspectRatioFrame, expectedFrame));
}

- (NSEvent *)mouseEventWithType:(NSEventType)type point:(CGPoint)point
{
  return [NSEvent mouseEventWithType:type
                            location:point
                       modifierFlags:0
                           timestamp:0
                        windowNumber:0
                             context:nil
                         eventNumber:0
                          clickCount:1
                            pressure:1];
}

- (DELayerResizeGestureRecognizer *)recognizerWithDirection:(CGPoint)direction initialFrame:(CGRect)frame
{
  DELayerResizeGestureRecognizer *recognizer = [[DELayerResizeGestureRecognizer alloc] initWithTarget:nil action:nil];
  recognizer.initialFrame = frame;
  recognizer.centerPoint = (CGPoint) {CGRectGetMidX(frame), CGRectGetMidY(frame)};
  recognizer.direction = direction;
  return recognizer;
}

@end
