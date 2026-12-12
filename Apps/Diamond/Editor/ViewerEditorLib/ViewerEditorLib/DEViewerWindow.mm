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

#import "DEViewerWindow.h"

#import <DesktopUIUtils/NSWindow+DEAdditions.h>
#import <EditorUtils/DEAnimationUtils.h>
#import <EditorUtils/DEGestureUtils.h>
#import <Utils/CGGeometry+DAdditions.h>
#import <Utils/DSetterDefines.h>
#import <pop/POP.h>

#import "DEViewerWindowThemeFrame.h"

static NSString *const kDEWindowFrameAnimationKey = @"window-frame-animation";

@interface NSWindow (Private)
+ (Class)frameViewClassForStyleMask:(NSWindowStyleMask)arg1;
- (BOOL)_minimizeToDock;
@end

@interface DEViewerWindow ()
@property (nonatomic, assign) BOOL windowHovered;
@property (atomic, assign) BOOL threadSafeIsFullScreen;
@end

@implementation DEViewerWindow {
  __weak NSTrackingArea *_trackingArea;
  __weak NSWindow *_parentWindowWhenDraggingBegan;
  BOOL _mouseInside;
  BOOL _draggingWindow;
  BOOL _notifiedOfDrag;
  CGRect _calculatedDragFrame;
  CGPoint _lastDragPoint;
  CGPoint _initialDragPoint;
  CGVector _dragVelocity;
  NSTimeInterval _startDragTime;

  // We can't just use a click gesture as the mouse doesn't move inside of our window, but we could be dragging the window
  // so we need to keep track of mouse position in screen coordinates to ensure we don't trigger an expand on drag
  CGPoint _mouseDownScreenPosition;
}

// We don't want minimize to actually minimize the window so override some stuff here
- (BOOL)_minimizeToDock
{
  if ([self.viewerWindowDelegate windowShouldMinimizeToDock:self]) {
    return [super _minimizeToDock];
  }
  return NO;
}

+ (Class)frameViewClassForStyleMask:(NSWindowStyleMask)arg1
{
  return [DEViewerWindowThemeFrame class];
}

// Do not restore when full screen, since it will cause us to reopen with a full screen editor.
- (BOOL)isRestorable
{
  return !self
            .threadSafeIsFullScreen; // Note this is accessed on a background thread, so we have an atomic variable to store this
}

- (BOOL)canBecomeKeyWindow
{
  return !self.movableByWindowBackground;
}

- (instancetype)initWithContentRect:(NSRect)contentRect
                          styleMask:(NSWindowStyleMask)style
                            backing:(NSBackingStoreType)bufferingType
                              defer:(BOOL)flag
{
  self = [super initWithContentRect:contentRect styleMask:style backing:bufferingType defer:flag];
  if (!self) {
    return nil;
  }

  // Hide the title
  self.titleVisibility = NSWindowTitleHidden;

  [[NSNotificationCenter defaultCenter] addObserver:self
                                           selector:@selector(beganDragging:)
                                               name:NSWindowWillMoveNotification
                                             object:self];

  return self;
}

- (void)removeWindowStyleMask:(NSWindowStyleMask)mask
{
  self.styleMask &= ~mask;
}

- (void)addWindowStyleMask:(NSWindowStyleMask)mask
{
  self.styleMask |= mask;
}

- (void)setStyleMask:(NSWindowStyleMask)styleMask
{
  [super setStyleMask:styleMask];
  self.threadSafeIsFullScreen =
    self
      .isFullscreen; // Store this is a thread-safe atomic variable so we can access it from the background when saving
}

- (void)dealloc
{
  [_trackingArea.owner removeTrackingArea:_trackingArea];
}

- (void)beganDragging:(NSNotification *)notification
{
  if (_draggingWindow) {
    return;
  }
  _notifiedOfDrag = NO;
  _draggingWindow = YES;
  _calculatedDragFrame = self.frame;
  _startDragTime = CACurrentMediaTime();
  _initialDragPoint = [self.floatingWindowParent mouseLocationOutsideOfEventStream];
  _lastDragPoint = _initialDragPoint;
}

- (void)setContentView:(__kindof NSView *)contentView
{
  [super setContentView:contentView];
  [_trackingArea.owner removeTrackingArea:_trackingArea];
  [self addTrackingAreaForTitleShowHideEvents];
}

- (void)addTrackingAreaForTitleShowHideEvents
{
  NSTrackingArea *area =
    [[NSTrackingArea alloc] initWithRect:self.contentView.bounds
                                 options:NSTrackingMouseEnteredAndExited | NSTrackingActiveAlways |
                                 NSTrackingInVisibleRect | NSTrackingEnabledDuringMouseDrag | NSTrackingCursorUpdate
                                   owner:self.contentView
                                userInfo:nil];
  [self.contentView addTrackingArea:area];
  _trackingArea = area;
}

- (void)setWindowHovered:(BOOL)windowHovered
{
  DSetterReturnIfSameValue(_windowHovered, windowHovered);

  // To allow us to hide the cursor even when the window is not key we check our internal hovered status and then call
  // into our delegate to allow it to forward on that the cursor needs to be updated
  BOOL hoveredStatusChanged = (!_windowHovered && windowHovered) || (_windowHovered && !windowHovered);
  if (hoveredStatusChanged) {
    [self.viewerWindowDelegate window:self updateCursorForMouseInside:windowHovered];
  }

  _windowHovered = windowHovered;
  [self.viewerWindowDelegate window:self hoverUpdated:_windowHovered];
}

- (BOOL)isHovered
{
  return _windowHovered;
}

- (void)mouseEntered:(NSEvent *)event
{
  [super mouseEntered:event];
  if (![self eventOccursInTitleBar:event]) {
    self.windowHovered = YES;
  }
  _mouseInside = YES;
}

- (void)mouseExited:(NSEvent *)event
{
  [super mouseExited:event];
  self.windowHovered = NO;
  _mouseInside = NO;
}

- (NSWindow *)floatingWindowParent
{
  return self.viewerWindowDelegate.floatingWindowParent;
}

- (void)updateDragging:(NSEvent *)event
{
  CGPoint current = [self.floatingWindowParent mouseLocationOutsideOfEventStream];
  BOOL mouseDown = (([NSEvent pressedMouseButtons] & (1 << 0)) != 0);

  if (mouseDown) {
    if (!_notifiedOfDrag) {
      // Don't bother updating until we've moved at least the allowed movement
      if (CGPointDistance(_initialDragPoint, current) < allowedMovementForValidGesture()) {
        return;
      }

      _notifiedOfDrag = YES;
      [self.viewerWindowDelegate windowBeganDragging:self];
    }

    CGSize dragOffset = CGSizeMake(current.x - _lastDragPoint.x, current.y - _lastDragPoint.y);
    // OS X doesn't update our frame right away when dragging but we need to know the final frame
    // immediately to smoothly animate so keep track of it ourselves
    _calculatedDragFrame = (CGRect) {{round(_calculatedDragFrame.origin.x + dragOffset.width),
                                      round(_calculatedDragFrame.origin.y + dragOffset.height)},
                                     _calculatedDragFrame.size};
    [self.viewerWindowDelegate window:self draggingUpdatedWithCalculatedFrame:_calculatedDragFrame];
    _lastDragPoint = current;
  } else {
    if (_notifiedOfDrag) {
      // Finished dragging
      // Calculate the average velocity of this drag
      NSTimeInterval currentEventTime = CACurrentMediaTime();
      NSTimeInterval elapsedTime = currentEventTime - _startDragTime;
      CGSize dragOffset = CGSizeMake(current.x - _initialDragPoint.x, current.y - _initialDragPoint.y);
      _dragVelocity = CGVectorMake(dragOffset.width / elapsedTime, dragOffset.height / elapsedTime);

      // Mouse is not down so end dragging
      [self.viewerWindowDelegate window:self
              endedDraggingWithVelocity:_dragVelocity
                         resultingFrame:_calculatedDragFrame];
    }
    _draggingWindow = NO;
    _notifiedOfDrag = NO;
  }
}

- (void)sendEvent:(NSEvent *)event
{
  [super sendEvent:event];

  // We only care about our window events
  if (event.window != self) {
    return;
  }

  if (_mouseInside && event.type == NSEventTypeLeftMouseDown) {
    _mouseDownScreenPosition = [NSEvent mouseLocation];
  }

  if (_mouseInside && event.type == NSEventTypeLeftMouseUp) {
    if (CGPointDistance(_mouseDownScreenPosition, [NSEvent mouseLocation]) < allowedMovementForValidGesture()) {
      [self.viewerWindowDelegate windowWasClicked:self];
    }
  }

  // Invalidate hovering status if our mouse is inside.
  if (_mouseInside && event.type == NSEventTypeMouseMoved) {
    self.windowHovered = ![self eventOccursInTitleBar:event];
  }
  // Update status if we are dragging the window
  if (_draggingWindow) {
    [self updateDragging:event];
  }
}

- (void)cancelOperation:(id)sender
{
  [self.viewerWindowDelegate windowReceivedCancelOperation:self];
}

- (void)toggleFullScreen:(id)sender
{
  if (self.isFullscreen) {
    // Make sure we exit fullscreen before adding ourselves as a child again
    [super toggleFullScreen:sender];
  } else {
    if (self.parentWindow) {
      [self.parentWindow removeChildWindow:self];
    }
    // Make sure we remove ourselves as a child window first
    [super toggleFullScreen:sender];
  }
}

#pragma mark - Frame Animation

- (void)_animateWindowPosition:(CGPoint)point
{
  [self animateWindowFrame:(CGRect) {point, self.frame.size}];
}

- (void)setFrameOrigin:(NSPoint)point
{
  if (_allowAnimatedFrameChanges && [self pop_animationForKey:kDEWindowFrameAnimationKey]) {
    [self _animateWindowPosition:point];
  } else {
    [super setFrameOrigin:point];
  }
}

- (void)setFrame:(NSRect)frameRect display:(BOOL)flag setViaAnimation:(BOOL)inAnimation
{
  if (!inAnimation && [self pop_animationForKey:kDEWindowFrameAnimationKey]) {
    [self animateWindowFrame:frameRect];
  } else {
    [super setFrame:frameRect display:flag];
  }
}

- (void)setFrame:(NSRect)frameRect display:(BOOL)flag
{
  if (_allowAnimatedFrameChanges) {
    [self setFrame:frameRect display:flag setViaAnimation:NO];
  } else {
    [super setFrame:frameRect display:flag];
  }
}

- (void)setFrameWithoutAnimation:(CGRect)frame
{
  [self invalidateWindowAnimation];
  [super setFrame:frame display:YES];
}

- (void)animateWindowFrame:(CGRect)frame
{
  if (!_allowAnimatedFrameChanges) {
    [super setFrame:frame display:YES];
    return;
  }

  POPSpringAnimation *ps = [self pop_animationForKey:kDEWindowFrameAnimationKey];
  if (!ps) {
    ps = [POPSpringAnimation animation];
    ps.property = [POPAnimatableProperty propertyWithName:kDEWindowFrameAnimationKey
                                              initializer:^(POPMutableAnimatableProperty *prop) {
                                                prop.readBlock = ^(NSWindow *window, CGFloat *vs) {
                                                  vs[0] = window.frame.origin.x;
                                                  vs[1] = window.frame.origin.y;
                                                  vs[2] = window.frame.size.width;
                                                  vs[3] = window.frame.size.height;
                                                };
                                                prop.writeBlock = ^(DEViewerWindow *window, const CGFloat *vs) {
                                                  CGRect newFrame = CGRectMake(vs[0], vs[1], vs[2], vs[3]);
                                                  [window setFrame:newFrame display:YES setViaAnimation:YES];
                                                };
                                                prop.threshold = 0.0001;
                                              }];
    // NOTE: We don't want the window to be too bouncy or it wiggles at the end.
    ps.dynamicsFriction = fromQCFriction(16);
    ps.dynamicsTension = fromQCTension(80);
    [self pop_addAnimation:ps forKey:kDEWindowFrameAnimationKey];
  }
  ps.toValue = [NSValue valueWithCGRect:frame];
}

- (void)invalidateWindowAnimation
{
  [self pop_removeAnimationForKey:kDEWindowFrameAnimationKey];
}

- (BOOL)canBecomeMainWindow
{
  return NO;
}

@end
