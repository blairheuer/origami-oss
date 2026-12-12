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

#import "DELayerHandleView.h"

#import <Common/DRCursor.h>
#import <EditorUtils/NSBundle+ImageLoading.h>

@implementation DELayerHandleView

- (instancetype)initWithFrame:(NSRect)frameRect
{
  self = [super initWithFrame:frameRect];
  if (self) {
    const NSTrackingAreaOptions options = NSTrackingInVisibleRect | NSTrackingActiveAlways | NSTrackingMouseMoved |
      NSTrackingMouseEnteredAndExited | NSTrackingEnabledDuringMouseDrag;
    NSTrackingArea *trackingArea = [[NSTrackingArea alloc] initWithRect:CGRectZero
                                                                options:options
                                                                  owner:self
                                                               userInfo:nil];
    [self addTrackingArea:trackingArea];
  }
  return self;
}

- (DRCursor *)cursorForIndex:(NSUInteger)index modifierFlags:(NSEventModifierFlags)flags
{
  const NSUInteger addInteractionHandleIndex = 8;
  BOOL command = (flags & NSEventModifierFlagCommand) != 0;
  if (command) {
    NSString *names[9] = {
      @"Rotate3",
      @"Rotate2",
      @"Rotate1",
      @"Rotate4",
      @"Rotate0",
      @"Rotate5",
      @"Rotate6",
      @"Rotate7",
      @"Rotate0",
    };
    DRCursor *cursor;
    if (index == addInteractionHandleIndex) {
      cursor = [DRCursor arrowCursor];
    } else {
      NSString *name = names[index];
      NSImage *cursorImage = [self.class bundleImageNamed:name];
      cursor = [[DRCursor alloc] initWithImage:cursorImage
                                       hotSpot:(CGPoint) {cursorImage.size.width / 2, cursorImage.size.height / 2}];
    }
    return cursor;
  } else {
    NSString *names[9] = {
      @"Resize3",
      @"Resize2",
      @"Resize1",
      @"Resize0",
      @"Resize0",
      @"Resize1",
      @"Resize2",
      @"Resize3",
      @"Resize0",
    };
    DRCursor *cursor;
    if (index == addInteractionHandleIndex) {
      cursor = [DRCursor arrowCursor];
    } else {
      NSString *name = names[index];
      NSImage *cursorImage = [self.class bundleImageNamed:name];
      cursor = [[DRCursor alloc] initWithImage:cursorImage
                                       hotSpot:(CGPoint) {cursorImage.size.width / 2, cursorImage.size.height / 2}];
    }
    return cursor;
  }
}

- (void)mouseEntered:(NSEvent *)theEvent
{
  DRCursor *cursor = [self cursorForIndex:self.cursorIndex modifierFlags:theEvent.modifierFlags];
  [cursor push];
}

- (void)mouseMoved:(NSEvent *)theEvent
{
  DRCursor *cursor = [self cursorForIndex:self.cursorIndex modifierFlags:theEvent.modifierFlags];
  [cursor set];
}

- (void)mouseExited:(NSEvent *)theEvent
{
  [DRCursor pop];
}

@end
