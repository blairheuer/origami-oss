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

#import "DEPanUtils.h"

#import <Carbon/Carbon.h>
#import <Common/DRCursor.h>

@implementation DEPanUtils {
  BOOL _spacePressed;
  BOOL _middleMousePressed;
  DRCursor *_prevCursor;
  NSPoint _startingScrollPosition;
}

- (instancetype)initWithDelegate:(id<DEPanUtilsDelegate>)delegate
{
  self = [super init];
  if (!self) {
    return nil;
  }

  self.delegate = delegate;

  return self;
}

#pragma mark - Event Processing

- (BOOL)processKeyDownEvent:(NSEvent *)event
{
  if (event.keyCode == kVK_Space) {
    if (!_spacePressed) {
      _spacePressed = YES;
      [self willStartPan];
    }
    if (!([[DRCursor currentCursor] isEqual:[DRCursor openHandCursor]] ||
          [[DRCursor currentCursor] isEqual:[DRCursor closedHandCursor]])) {
      [[DRCursor openHandCursor] set];
    }
    return YES;
  } else if (_spacePressed && _isPanning) {
    [self cancelPan];
  }
  return NO;
}

- (BOOL)processKeyUpEvent:(NSEvent *)event
{
  if (event.keyCode == kVK_Space) {
    _spacePressed = NO;
    if (_isPanning) {
      [self didEndPan];
    }
    return YES;
  }
  return NO;
}

- (BOOL)processMouseDownEvent:(NSEvent *)event
{
  if (_isPanning) {
    [[DRCursor closedHandCursor] set];
    _startingScrollPosition = _delegate.visibleRect.origin;
    return YES;
  }
  return NO;
}

- (BOOL)processMouseUpEvent:(NSEvent *)event
{
  if (_isPanning) {
    [[DRCursor openHandCursor] set];
    return YES;
  }
  return NO;
}

- (BOOL)processMouseDraggedEvent:(NSEvent *)event
{
  if (_isPanning) {
    [[DRCursor closedHandCursor] set];
    CGPoint offsetPoint = CGPointZero;
    offsetPoint.x = _startingScrollPosition.x -= event.deltaX / _delegate.zoomLevel;
    offsetPoint.y = _startingScrollPosition.y -= event.deltaY / _delegate.zoomLevel;
    [_delegate panToPoint:offsetPoint];
    return YES;
  }
  return NO;
}

- (BOOL)processOtherMouseDownEvent:(NSEvent *)event
{
  [self willStartPan];
  [[DRCursor closedHandCursor] set];
  _startingScrollPosition = _delegate.visibleRect.origin;
  return YES;
}

- (BOOL)processOtherMouseUpEvent:(NSEvent *)event
{
  if (_isPanning) {
    [[DRCursor openHandCursor] set];
    [self cancelPan];
    return YES;
  }
  return NO;
}

- (BOOL)processOtherMouseDraggedEvent:(NSEvent *)event
{
  if (_isPanning) {
    [[DRCursor closedHandCursor] set];
    CGPoint offsetPoint = CGPointZero;
    offsetPoint.x = _startingScrollPosition.x -= event.deltaX / _delegate.zoomLevel;
    offsetPoint.y = _startingScrollPosition.y -= event.deltaY / _delegate.zoomLevel;
    [_delegate panToPoint:offsetPoint];
    return YES;
  }
  return NO;
}

- (void)reset
{
  if (_isPanning) {
    [self cancelPan];
  }

  _spacePressed = NO;
}

#pragma mark - Notifications

- (void)willStartPan
{
  _isPanning = YES;
  _prevCursor = [DRCursor currentCursor];

  [_delegate viewWillStartPan];
}

- (void)didEndPan
{
  _isPanning = NO;
  [self _resetCursor];

  [_delegate viewDidEndPan];
}

- (void)cancelPan
{
  _isPanning = NO;
  _spacePressed = NO;
  [self _resetCursor];

  [_delegate viewDidCancelPan];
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
