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

#import "DEZoomSelectionUtils.h"

#import <Carbon/Carbon.h>
#import <Common/DRCursor.h>
#import <EditorUtils/NSBundle+ImageLoading.h>

@implementation DEZoomSelectionUtils {
  BOOL _zPressed;
  DRCursor *_prevCursor;
  NSPoint _startingPoint;

  CGRect _zoomedRect;
  BOOL _mouseHasBeenDragged;

  DRCursor *_zoomInCursor;
  DRCursor *_zoomOutCursor;
  DRCursor *_zoomCursor;

  BOOL _zoomOutEnabled;
  NSTimeInterval _downTime;
}

- (void)_createZoomCursors
{
  NSImage *zoomInImage = [self.class bundleImageNamed:@"zoom-cursor-in.tiff"];
  NSImage *zoomOutImage = [self.class bundleImageNamed:@"zoom-cursor-out.tiff"];
  _zoomInCursor = [[DRCursor alloc] initWithImage:zoomInImage
                                          hotSpot:(CGPoint) {zoomInImage.size.width / 2, zoomInImage.size.height / 2}];
  _zoomOutCursor =
    [[DRCursor alloc] initWithImage:zoomOutImage
                            hotSpot:(CGPoint) {zoomOutImage.size.width / 2, zoomOutImage.size.height / 2}];
}

- (instancetype)initWithDelegate:(id<DEZoomToSelectionUtilsDelegate>)delegate
{
  self = [super init];
  if (!self) {
    return nil;
  }

  self.delegate = delegate;
  [self _createZoomCursors];

  return self;
}

static BOOL _isZKeyPressed(NSEvent *event)
{
  // Validate that Z key is pressed but with no combination of CTRL, Shift, CMD or Fn keys (Option is allowed for Zoom out)
  return (event.keyCode == kVK_ANSI_Z &&
          (event.modifierFlags &
           (NSEventModifierFlagControl | NSEventModifierFlagCommand | NSEventModifierFlagShift |
            NSEventModifierFlagFunction)) == 0);
}

#pragma mark - Event Processing

- (BOOL)processKeyDownEvent:(NSEvent *)event
{
  if (_isZKeyPressed(event)) {
    if (!_zPressed) {
      _zPressed = YES;
      [self willStartZoomToSelection];
    }

    if ((event.modifierFlags & NSEventModifierFlagOption) != 0 && !_mouseHasBeenDragged) {
      _zoomCursor = _zoomOutCursor;
      _zoomOutEnabled = YES;
    } else {
      _zoomOutEnabled = NO;
      _zoomCursor = _zoomInCursor;
    }

    [_zoomCursor set];
    return YES;
  } else if (_zPressed && _isZoomToSelection) {
    [self cancelZoom];
  }
  return NO;
}

- (BOOL)processKeyUpEvent:(NSEvent *)event
{
  if (event.keyCode == kVK_ANSI_Z) {
    _zPressed = NO;
    if (_isZoomToSelection) {
      [self endZoomToSelection];
    }
  }
  return NO;
}

- (BOOL)processMouseDownEvent:(NSEvent *)event
{
  if (_isZoomToSelection) {
    if (!([[DRCursor currentCursor] isEqual:_zoomCursor])) {
      [_zoomCursor set];
    }

    _startingPoint = [_delegate pointInViewCoordinates:[event locationInWindow]];
    [_delegate viewHasUpdatedSelectionRect:{{_startingPoint}, {NSZeroSize}}];
    _mouseHasBeenDragged = NO;
    _downTime = event.timestamp;
    return YES;
  }
  return NO;
}

// Empirical value, we might modify it later.
static const CGFloat DECanvasMinZoomRectangleSizeComponent = 2.;

- (BOOL)processMouseUpEvent:(NSEvent *)event
{
  if (_isZoomToSelection) {
    if (_mouseHasBeenDragged &&
        (CGRectGetWidth(_zoomedRect) > DECanvasMinZoomRectangleSizeComponent &&
         CGRectGetHeight(_zoomedRect) > DECanvasMinZoomRectangleSizeComponent)) {
      [_delegate zoomToSelection:_zoomedRect];
      [_delegate viewDidEndZoomToSelection];
    } else {
      NSPoint pointInContentView = [_delegate pointInContentCoordinates:_startingPoint];
      CGFloat magnificationFactor = _zoomOutEnabled ? 0.5 : 2.0;
      [_delegate zoomToPoint:pointInContentView magnification:_delegate.zoomLevel * magnificationFactor];
    }
    _mouseHasBeenDragged = NO;
    return YES;
  }
  return NO;
}

- (BOOL)processMouseDraggedEvent:(NSEvent *)event
{
  if (_isZoomToSelection) {
    if (!([[DRCursor currentCursor] isEqual:_zoomCursor])) {
      [_zoomCursor set];
    }
    _zoomOutEnabled = NO;
    _mouseHasBeenDragged = YES;
    NSPoint currentPoint = [_delegate pointInViewCoordinates:[event locationInWindow]];
    CGRect newRect = CGRectStandardize(CGRectMake(
      _startingPoint.x, _startingPoint.y, currentPoint.x - _startingPoint.x, currentPoint.y - _startingPoint.y));
    [_delegate viewHasUpdatedSelectionRect:newRect];
    _zoomedRect = [_delegate rectInDocumentCoordinates:newRect];
  }
  return NO;
}

- (void)reset
{
  if (_isZoomToSelection) {
    [self cancelZoom];
  }

  _zPressed = NO;
}

#pragma mark - Notifications

- (void)willStartZoomToSelection
{
  _isZoomToSelection = YES;
  _prevCursor = [DRCursor currentCursor];

  [_delegate viewWillStartZoomToSelection];
}

- (void)endZoomToSelection
{
  _isZoomToSelection = NO;
  [self _resetCursor];

  [_delegate viewDidEndZoomToSelection];
}

- (void)cancelZoom
{
  _isZoomToSelection = NO;
  _zPressed = NO;
  [self _resetCursor];

  [_delegate viewDidCancelZoomToSelection];
}

- (void)_resetCursor
{
  if (_prevCursor) {
    [_prevCursor set];
    _prevCursor = nil;
  } else {
    [[DRCursor arrowCursor] set];
  }
}

@end
