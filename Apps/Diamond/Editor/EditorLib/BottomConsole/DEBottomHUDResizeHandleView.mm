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

#import "DEBottomHUDResizeHandleView.h"

@implementation DEBottomHUDResizeHandleView {
  CGFloat _initialMouseY;
  BOOL _isDragging;
}

- (instancetype)initWithFrame:(NSRect)frame
{
  self = [super initWithFrame:frame];
  if (!self) {
    return nil;
  }
  _isDragging = NO;
  return self;
}

- (void)resetCursorRects
{
  [super resetCursorRects];
  [self addCursorRect:self.bounds cursor:[NSCursor resizeUpDownCursor]];
}

- (void)mouseDown:(NSEvent *)event
{
  _isDragging = YES;
  _initialMouseY = event.locationInWindow.y;
}

- (void)mouseDragged:(NSEvent *)event
{
  if (!_isDragging) {
    return;
  }

  CGFloat currentY = event.locationInWindow.y;
  // Positive delta means mouse moved up, which should increase the drawer height
  CGFloat delta = currentY - _initialMouseY;
  _initialMouseY = currentY;

  [self.delegate resizeHandleView:self didDragWithDelta:delta];
}

- (void)mouseUp:(NSEvent *)event
{
  if (_isDragging) {
    _isDragging = NO;
    [self.delegate resizeHandleViewDidEndDrag:self];
  }
}

@end
