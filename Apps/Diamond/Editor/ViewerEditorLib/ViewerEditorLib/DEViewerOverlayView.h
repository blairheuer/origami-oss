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

#import <DEView/DEView.h>
#import <Utils/DDefines.h>

@interface DEViewerOverlayView : DEView

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithFrame:(NSRect)frameRect NS_DESIGNATED_INITIALIZER;
D_INIT_WITH_CODER_UNAVAILABLE

#pragma mark - Generic

// Whether the viewer is expanded.
@property (nonatomic, assign) BOOL expanded;

// Whether the mouse pointer is inside the view.
@property (nonatomic, assign) BOOL mousePointerInside;

// The renderer view whose interactive subviews receive mouse events through this overlay.
@property (nullable, nonatomic, weak) NSView *mouseEventPassthroughView;

#pragma mark - Touch Point

// Whether to show the touch point.
@property (nonatomic, assign) BOOL useTouchPoint;

// Whether the user wants the touch point to auto hide.
@property (nonatomic, assign) BOOL autoHideTouchHint;

// The current transform to scale the touch point the same as the screen/device.
@property (nonatomic, assign) CATransform3D touchTransform;

// Whether the user wants the touch point to scale in size with force touch.
@property (nonatomic, assign) BOOL scaleTouchHintWithForce;

// The current amount of force touch.
@property (nonatomic, assign) CGFloat touchForce;

@end
