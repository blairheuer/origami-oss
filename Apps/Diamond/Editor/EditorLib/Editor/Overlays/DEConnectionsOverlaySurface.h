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

#import <Cocoa/Cocoa.h>
#import <Utils/DDefines.h>

@class DEDraggingConnectionOverlay;

NS_ASSUME_NONNULL_BEGIN

/**
 This protocol allows responders to receive certain mouse events from the overlay.
 NOTE: mouse events will block interaction for windows underneath the overlay and should only be used during interactions where that's ok
 e.g. For connection dragging where the gesture is a blocking gesture
 */
@protocol DEFloatingOverlayMouseResponder <NSObject>

- (void)mouseMoved:(NSEvent *)event;

- (void)mouseClicked:(NSEvent *)event;

@end

/**
 This object creates a window that sits above everything in the editor (including the floating viewer)
 It is needed to draw connection above everything in the editor.
 */
D_FINAL_CLASS
@interface DEConnectionsOverlaySurface : NSObject

D_INIT_AND_NEW_UNAVAILABLE

/**
 Creates a new overlay surface with the specified parent window.
 The internal floating window will actually be sized to fit the entire screen that the parent window is on.
 When the parent window changes screen, then this window will be sized to fit that screen

 @param parentWindow The parent window/owner of this floating overlay window
 */
- (instancetype)initWithParentWindow:(NSWindow *)parentWindow NS_DESIGNATED_INITIALIZER;

/**
  Adds the inner window into the the window's hierarchy.
 */
- (void)install;

/**
 Begins a dragging connection overlay and returns an overlay controller object to interop with the floating view.

 @param point The initial point of the connection - this should be in screen coordinates.
 @param width The thickness of the line to draw.
 @param color The color of the line.
 @param color The color of the line when the connection is over a valid drag target (e.g. a port).
 @return An instance which should be held weakly that provides methods to update the connection.
 */
- (DEDraggingConnectionOverlay *)beginDraggingConnectionWithPoint:(CGPoint)point
                                                        lineWidth:(CGFloat)width
                                                            color:(NSColor *)color
                                                       validColor:(NSColor *)validColor;

#pragma mark - Responders

/**
 Adds a new responder, causing the floating overlay window to start tracking mouse events

 @param responder The responder to receive events
 */
- (void)addMouseResponder:(id<DEFloatingOverlayMouseResponder>)responder;

/**
 Removes the specified responder, no-ops if the responder was never added.
 If the responder count has reset back to 0 then the floating overlay will stop listing to mouse events.
 Be sure to remove your responder when done!!

 @param responder The responder to remove
 */
- (void)removeMouseResponder:(id<DEFloatingOverlayMouseResponder>)responder;

#pragma mark - Helper Props/APIs

@property (nonatomic, readonly) CGPoint currentMousePositionInOverlay;

- (CGPoint)convertWindowPointToOverlay:(CGPoint)windowPoint;

- (CGPoint)convertOverlayPointToWindow:(CGPoint)overlayPoint;

@end

NS_ASSUME_NONNULL_END
