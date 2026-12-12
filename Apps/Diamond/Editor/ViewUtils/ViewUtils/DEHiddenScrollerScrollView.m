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

#import "DEHiddenScrollerScrollView.h"

// Hack so we can still scroll but not have scrollers
// Setting hidden on a scroller after being created doesn't seem to work so just
// always force the scroller to be hidden
@interface DEScroller : NSScroller
@end

@implementation DEScroller
+ (BOOL)isCompatibleWithOverlayScrollers
{
  return YES;
}

- (void)setHidden:(BOOL)flag
{
  // There appears to be a bug in AppKit where this ALWAYS needs to return YES to the super method for it to work.
  // More context in this post https://stackoverflow.com/questions/6031604/can-nsscrollview-scroll-if-sethashorizontalscrollerno
  [super setHidden:YES];
}

@end

@interface NSScrollView (Private)
+ (Class)_verticalScrollerClass;
+ (Class)_horizontalScrollerClass;
@end

@implementation DEHiddenScrollerScrollView

+ (Class)_verticalScrollerClass
{
  return [DEScroller class];
}

+ (Class)_horizontalScrollerClass
{
  return [DEScroller class];
}

// We still have to call -setHidden on the scroller and we ALSO have to always pass YES in the setHidden override.
- (void)setHasVerticalScroller:(BOOL)hasVerticalScroller
{
  [super setHasVerticalScroller:hasVerticalScroller];
  [self.verticalScroller setHidden:YES];
}

- (void)setHasHorizontalScroller:(BOOL)hasHorizontalScroller
{
  [super setHasHorizontalScroller:hasHorizontalScroller];
  [self.horizontalScroller setHidden:YES];
}

// We are going to fake smart zooming here so that it has a reasonable approximation.
// If at 100% magnification, animate to 150%. Otherwise, animate to 100%.
- (void)smartMagnifyWithEvent:(NSEvent *)event
{
  NSPoint locInWindow = event.locationInWindow;

  CGFloat magLevel = 1.0;
  if (self.magnification != 1.0) {
    magLevel = 1.0;
  } else {
    magLevel = 1.5;
  }

  NSPoint point = [self.superview convertPoint:locInWindow fromView:nil];
  point = [self.contentView convertPoint:point fromView:self.superview];

  [self.animator setMagnification:magLevel centeredAtPoint:point];
}

- (void)scrollWheel:(NSEvent *)event
{
  if (![self.delegate hiddenScrollerScrollViewDidZoom:event]) {
    [super scrollWheel:event];
  }
}

@end
