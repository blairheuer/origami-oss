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

@protocol DEViewerWindowDelegate;

@interface DEViewerWindow : NSWindow

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithContentRect:(NSRect)contentRect
                          styleMask:(NSWindowStyleMask)style
                            backing:(NSBackingStoreType)bufferingType
                              defer:(BOOL)flag NS_DESIGNATED_INITIALIZER;

@property (nonatomic, weak) id<DEViewerWindowDelegate> viewerWindowDelegate;

@property (nonatomic, readonly) BOOL isHovered;

@property (nonatomic, assign) BOOL allowAnimatedFrameChanges;

// Window Style
- (void)removeWindowStyleMask:(NSWindowStyleMask)mask;
- (void)addWindowStyleMask:(NSWindowStyleMask)mask;

// Animation
- (void)invalidateWindowAnimation;
- (void)animateWindowFrame:(CGRect)frame;
- (void)setFrameWithoutAnimation:(CGRect)frame;
- (void)setWindowHovered:(BOOL)windowHovered;

@end

@protocol DEViewerWindowDelegate <NSObject>

- (void)window:(NSWindow *)window hoverUpdated:(BOOL)hovered;

- (void)window:(NSWindow *)window updateCursorForMouseInside:(BOOL)mouseInside;

// Return NO to allow for custom minimize behavior
- (BOOL)windowShouldMinimizeToDock:(NSWindow *)window;

- (void)windowBeganDragging:(NSWindow *)window;

- (void)window:(NSWindow *)window draggingUpdatedWithCalculatedFrame:(CGRect)frame;

- (void)window:(NSWindow *)window endedDraggingWithVelocity:(CGVector)velocity resultingFrame:(CGRect)resultingFrame;

- (void)windowWasClicked:(NSWindow *)window;

- (void)windowReceivedCancelOperation:(NSWindow *)window;

// Allows us to transition into fullscreen and back without breaking parent<->child relationship
- (NSWindow *)floatingWindowParent;

@end
