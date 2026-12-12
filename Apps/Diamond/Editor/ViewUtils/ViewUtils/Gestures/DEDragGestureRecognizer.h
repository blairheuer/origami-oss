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

#import "DELoggableGestureRecognizer.h"
/**
 Similar to NSPanGestureRecognizer with the following features
   * Can delay the gesture start until a certain threshold has passed
   * Can delay the gesture start until the mouse has been held for a certain time
 */
@interface DEDragGestureRecognizer : DELoggableGestureRecognizer

D_INIT_AND_NEW_UNAVAILABLE

/**
 * Duration for long press after which gesture should begin, even if minimum movement has not occurred.
 * Set to 0 to disable functionality.
 */
@property (nonatomic, assign) CFTimeInterval beginAfterPressDuration;

/**
 * Distance mouse moved after which gesture should begin. See DEGestureUtils for a standard constant if you wish to use this
 */
@property (nonatomic, assign) CGFloat beginAfterMinimumMovement;

// Location in view using where the gesture began, since it must drag a certain distance before starting.
// Used when the gesture begins to find where it was hitting before the drag started.
- (CGPoint)beginLocationInView:(NSView *)view;

- (CGPoint)translationInView:(NSView *)view;
- (CGPoint)previousTranslationInView:(NSView *)view;
- (CGPoint)velocityInView:(NSView *)view;

@end
