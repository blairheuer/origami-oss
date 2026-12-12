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

#import "DEConnectionsOverlaySurface.h"

#import <EditorLib/DEDraggingConnectionOverlay.h>
#import <EditorUtils/DEGestureUtils.h>
#import <Utils/CGGeometry+DAdditions.h>

#import "DEFloatingOverlayItemController+Internal.h"
#import "DEFloatingOverlayViewController.h"
#import "DELayout.h"

@interface DEConnectionsOverlaySurface ()
- (void)itemControllerWasDismissed:(DEFloatingOverlayItemController *)controller;
@end

@interface DEFloatingOverlayWindow : NSWindow

- (instancetype)initWithSurface:(DEConnectionsOverlaySurface *)surface
                      andScreen:(NSScreen *)screen NS_DESIGNATED_INITIALIZER;
- (nonnull instancetype)initWithContentRect:(NSRect)contentRect
                                  styleMask:(NSWindowStyleMask)style
                                    backing:(NSBackingStoreType)backingStoreType
                                      defer:(BOOL)flag NS_UNAVAILABLE;

- (void)addMouseResponder:(id<DEFloatingOverlayMouseResponder>)responder;

- (void)removeMouseResponder:(id<DEFloatingOverlayMouseResponder>)responder;

@end

@interface DEFloatingOverlayWindow () <NSWindowDelegate>
@property (nullable, nonatomic, strong) DEFloatingOverlayViewController *contentViewController;
@end

@implementation DEFloatingOverlayWindow {
  NSHashTable<id<DEFloatingOverlayMouseResponder>> *_mouseResponders;
  // To simulate a mouse click
  CGPoint _mouseDownLocation;
  __weak DEConnectionsOverlaySurface *_surface;
}

@dynamic contentViewController;

- (instancetype)initWithSurface:(DEConnectionsOverlaySurface *)surface andScreen:(NSScreen *)screen
{
  self = [super initWithContentRect:CGRectZero
                          styleMask:NSWindowStyleMaskBorderless
                            backing:NSBackingStoreBuffered
                              defer:NO
                             screen:screen];
  if (!self) {
    return nil;
  }

  self.backgroundColor = [NSColor clearColor];
  self.opaque = NO;
  self.ignoresMouseEvents = YES;
  self.level = NSModalPanelWindowLevel;

  _mouseResponders = [NSHashTable weakObjectsHashTable];
  _surface = surface;
  self.contentViewController = [DEFloatingOverlayViewController new];

  return self;
}

- (void)itemControllerWasDismissed:(DEFloatingOverlayItemController *)controller
{
  [_surface itemControllerWasDismissed:controller];
}

- (void)addMouseResponder:(id<DEFloatingOverlayMouseResponder>)responder
{
  [_mouseResponders addObject:responder];
  [self _didUpdateMouseResponders];
}

- (void)removeMouseResponder:(id<DEFloatingOverlayMouseResponder>)responder
{
  [_mouseResponders removeObject:responder];
  [self _didUpdateMouseResponders];
}

- (void)_didUpdateMouseResponders
{
  if (_mouseResponders.count == 0) {
    // Stop receiving mouse events
    self.ignoresMouseEvents = YES;
    self.acceptsMouseMovedEvents = NO;
  } else {
    // Start receiving mouse events
    self.ignoresMouseEvents = NO;
    self.acceptsMouseMovedEvents = YES;
  }
}

- (void)mouseMoved:(NSEvent *)event
{
  for (id<DEFloatingOverlayMouseResponder> responder in _mouseResponders) {
    [responder mouseMoved:event];
  }
}

- (void)mouseDown:(NSEvent *)event
{
  _mouseDownLocation = event.locationInWindow;
}

- (void)mouseUp:(NSEvent *)event
{
  if (CGPointDistance(event.locationInWindow, _mouseDownLocation) < allowedMovementForValidGesture()) {
    // Grab a copy of the responders, as the call to the responder may result in it unregistering itself,
    // which mutates the underlying NSHashTable which is an exception if done while enumerating it.
    auto mouseResponders = _mouseResponders.allObjects;
    for (id<DEFloatingOverlayMouseResponder> responder in mouseResponders) {
      [responder mouseClicked:event];
    }
  }
}

@end

@implementation DEConnectionsOverlaySurface {
  NSMutableArray<__kindof DEFloatingOverlayItemController *> *_floatingOverlayControllers;
  __weak NSWindow *_parentWindow;
  DEFloatingOverlayWindow *_overlayWindow;

  // Store the current frame so we can toggle between 0 and the needed frame.
  NSRect _currentFrame;
}

- (instancetype)initWithParentWindow:(NSWindow *)parentWindow
{
  self = [super init];
  if (!self) {
    return nil;
  }

  NSScreen *screen = parentWindow.screen;
  _overlayWindow = [[DEFloatingOverlayWindow alloc] initWithSurface:self andScreen:screen];

  // Register for screen change events
  [[NSNotificationCenter defaultCenter] addObserver:self
                                           selector:@selector(windowDidChangeScreen:)
                                               name:NSWindowDidChangeScreenNotification
                                             object:parentWindow];

  _floatingOverlayControllers = [NSMutableArray array];
  _parentWindow = parentWindow;

  // Set our initial frame
  _currentFrame = screen.frame;
  [_overlayWindow setFrame:{.size = CGSizeZero} display:NO];

  return self;
}

- (void)install
{
  [_overlayWindow orderFrontRegardless];
}

- (void)_ensureOverlayWindowIsVisibleAndSized
{
  [_overlayWindow setFrame:_currentFrame display:YES];
}

- (DEDraggingConnectionOverlay *)beginDraggingConnectionWithPoint:(CGPoint)point
                                                        lineWidth:(CGFloat)width
                                                            color:(NSColor *)color
                                                       validColor:(NSColor *)validColor
{
  [self _ensureOverlayWindowIsVisibleAndSized];
  DEDraggingConnectionOverlay *overlay = [[DEDraggingConnectionOverlay alloc] initWithStartPoint:point
                                                                                       lineWidth:width
                                                                                           color:color
                                                                                      validColor:validColor];
  [self _addOverlayController:overlay];
  return overlay;
}

#pragma mark - Overlay Helpers

- (void)_addOverlayController:(DEFloatingOverlayItemController *)overlayController
{
  // Ensure we setup the responder chain
  overlayController.nextResponder = _overlayWindow;
  [_floatingOverlayControllers addObject:overlayController];
  // Add the view (loading it if required)
  if (!overlayController.view) {
    [overlayController loadView];
  }
  [_overlayWindow.contentViewController.view addSubview:overlayController.view];
}

- (CGPoint)currentMousePositionInOverlay
{
  // Make sure our window is visible here
  [self _ensureOverlayWindowIsVisibleAndSized];
  CGPoint mouseLocationInHost =
    [_overlayWindow.contentViewController.view convertPoint:[_overlayWindow mouseLocationOutsideOfEventStream]
                                                   fromView:nil];
  CGFloat scale = _overlayWindow.screen.backingScaleFactor;
  CGPoint roundedMouseLocation = {
    .x = round(mouseLocationInHost.x / scale) * scale,
    .y = round(mouseLocationInHost.y / scale) * scale,
  };
  return roundedMouseLocation;
}

- (CGPoint)convertWindowPointToOverlay:(CGPoint)windowPoint
{
  // Make sure our window is visible here
  [self _ensureOverlayWindowIsVisibleAndSized];
  CGRect windowRect = {windowPoint, CGSizeZero};
  const auto convertedRect = [_parentWindow convertRectToScreen:windowRect];
  const auto screenOrigin = [_overlayWindow convertRectFromScreen:convertedRect].origin;

  // Flip the Y coordinate based on the calculated frame height
  return CGPointMake(screenOrigin.x, _currentFrame.size.height - screenOrigin.y);
}

- (CGPoint)convertOverlayPointToWindow:(CGPoint)overlayPoint
{
  CGRect overlayRect = {[_overlayWindow.contentViewController.view convertPoint:overlayPoint toView:nil], CGSizeZero};
  return [_parentWindow convertRectFromScreen:[_overlayWindow convertRectToScreen:overlayRect]].origin;
}

#pragma mark - NSWindowDelegate

- (void)windowDidChangeScreen:(NSNotification *)notification
{
  NSWindow *parentWindow = notification.object;
  _currentFrame = parentWindow.screen.frame;
  [_overlayWindow setFrame:CGRectZero display:NO];
}

#pragma mark - DEFloatingOverlayItemControllerResponder

- (void)itemControllerWasDismissed:(DEFloatingOverlayItemController *)controller
{
  controller.nextResponder = nil;
  [controller.view removeFromSuperview];
  [_floatingOverlayControllers removeObject:controller];

  // At the end of this call we have finished the connection, so we need to "turn off" the overlay window
  [_overlayWindow setFrame:CGRectZero display:NO];
}

#pragma mark - Responders

- (void)addMouseResponder:(id<DEFloatingOverlayMouseResponder>)responder
{
  [_overlayWindow addMouseResponder:responder];
}

- (void)removeMouseResponder:(id<DEFloatingOverlayMouseResponder>)responder
{
  [_overlayWindow removeMouseResponder:responder];
}

@end
