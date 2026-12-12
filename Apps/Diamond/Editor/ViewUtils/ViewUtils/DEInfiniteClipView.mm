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

#import "DEInfiniteClipView.h"

#import <algorithm>
#import <cmath>

NS_ASSUME_NONNULL_BEGIN

/// The visible rect is recentered once it comes closer than this to an edge of the document view. It has to be
/// larger than the distance of a single scroll event, or the scroll view would hit the edge first.
static const CGFloat kDEInfiniteClipViewEdgeMargin = 500;

CGFloat constrainMagnificationLevel(CGFloat magnification, CGFloat min, CGFloat max)
{
  const CGFloat powerOfTwo = std::exp2(std::round(std::log(magnification) / std::log(2.0)));
  return std::max(min, std::min(powerOfTwo, max));
}

CGSize maxInfiniteScrollSize(CGFloat minMagnification)
{
  const CGSize visibleScreenSize = NSScreen.mainScreen.visibleFrame.size;
  return CGSizeMake(visibleScreenSize.width / minMagnification, visibleScreenSize.height / minMagnification);
}

static CGFloat DECenteringOrigin(CGFloat visibleLength, CGFloat documentLength)
{
  return std::floor((documentLength - visibleLength) / 2);
}

@implementation DEInfiniteClipView {
  BOOL _recentering;
  BOOL _recenterPending;
}

- (instancetype)initWithFrame:(NSRect)frameRect
{
  if ((self = [super initWithFrame:frameRect])) {
    self.postsBoundsChangedNotifications = YES;
    NSNotificationCenter *const center = NSNotificationCenter.defaultCenter;
    [center addObserver:self
               selector:@selector(_geometryDidChange:)
                   name:NSViewBoundsDidChangeNotification
                 object:self];
    [center addObserver:self selector:@selector(_geometryDidChange:) name:NSViewFrameDidChangeNotification object:self];
  }
  return self;
}

- (BOOL)drawsBackground
{
  return NO;
}

- (NSRect)constrainBoundsRect:(NSRect)proposedBounds
{
  NSRect bounds = [super constrainBoundsRect:proposedBounds];
  if (!_centersDocumentView) {
    return bounds;
  }
  const NSSize documentSize = self.documentView.frame.size;
  if (NSWidth(proposedBounds) >= documentSize.width) {
    bounds.origin.x = DECenteringOrigin(NSWidth(bounds), documentSize.width);
  }
  if (NSHeight(proposedBounds) >= documentSize.height) {
    bounds.origin.y = DECenteringOrigin(NSHeight(bounds), documentSize.height);
  }
  return bounds;
}

- (void)scrollToPoint:(NSPoint)newOrigin
{
  // Skips NSClipView's animated scrolling: an animation in flight would keep heading for a point in the
  // coordinates from before a recenter.
  [self setBoundsOrigin:newOrigin];
}

#pragma mark - Recentering

/// How far the bounds origin has to move for the visible rect to sit in the middle of the document view, or zero
/// while the visible rect is far enough from every edge.
- (NSPoint)_offsetToDocumentCenter
{
  const NSRect document = self.documentView.frame;
  const NSRect visible = self.bounds;
  const NSRect allowed = NSInsetRect(document, kDEInfiniteClipViewEdgeMargin, kDEInfiniteClipViewEdgeMargin);
  if (NSMinX(visible) >= NSMinX(allowed) && NSMaxX(visible) <= NSMaxX(allowed) && NSMinY(visible) >= NSMinY(allowed) &&
      NSMaxY(visible) <= NSMaxY(allowed)) {
    return NSZeroPoint;
  }
  return NSMakePoint(NSMinX(document) + std::round((NSWidth(document) - NSWidth(visible)) / 2) - NSMinX(visible),
                     NSMinY(document) + std::round((NSHeight(document) - NSHeight(visible)) / 2) - NSMinY(visible));
}

- (void)_geometryDidChange:(NSNotification *)notification
{
  if (_preventInfiniteScroll || _recentering || _recenterPending ||
      NSEqualPoints([self _offsetToDocumentCenter], NSZeroPoint)) {
    return;
  }
  // NSScrollView loses track of a scroll in progress when the bounds change from inside this notification.
  _recenterPending = YES;
  auto __weak weakSelf = self;
  dispatch_async(dispatch_get_main_queue(), ^{
    [weakSelf _performPendingRecenter];
  });
}

- (void)_performPendingRecenter
{
  _recenterPending = NO;
  const NSPoint offset = [self _offsetToDocumentCenter];
  if (NSEqualPoints(offset, NSZeroPoint)) {
    return;
  }
  _recentering = YES;
  NSView *_Nullable const documentView = self.documentView;
  const NSPoint documentOrigin = documentView.bounds.origin;
  [documentView setBoundsOrigin:NSMakePoint(documentOrigin.x - offset.x, documentOrigin.y - offset.y)];
  const NSPoint origin = self.bounds.origin;
  [self setBoundsOrigin:NSMakePoint(origin.x + offset.x, origin.y + offset.y)];
  _recentering = NO;
}

@end

NS_ASSUME_NONNULL_END
