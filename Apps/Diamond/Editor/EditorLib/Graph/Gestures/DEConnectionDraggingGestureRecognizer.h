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

#ifndef DE_DEConnectionDraggingGestureRecognizer_h
#define DE_DEConnectionDraggingGestureRecognizer_h

#import <AppKit/AppKit.h>
#import <Utils/DDefines.h>
#import <perflogger/c_api/qpl.h>

@interface DEConnectionDraggingGestureRecognizer : NSGestureRecognizer

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithTarget:(id)target action:(SEL)action NS_DESIGNATED_INITIALIZER;
D_INIT_WITH_CODER_UNAVAILABLE

/**
 Defaults to NO, but can be set to YES to allow escape to set the gesture state to failed and cancel the drag
 */
@property (nonatomic, assign) BOOL allowEscapeToCancelGesture;

/**
 * The time that the current event started in this recognizer. This is updated each time the gesture recognier
 * receives a new event, such as mouse down and mouse moved. This is useful for performance logging to get
 * the start time of an action. It uses QPLGetTimestamp().
 */
@property (nonatomic, readonly) QPLTimestamp currentFrameBeginTime;

// Location in view using where the gesture began, since it must drag a certain distance before starting.
// Used when the gesture begins to find where it was hitting before the drag started.
- (CGPoint)beginLocationInView:(NSView *)view;

@end
#endif // DE_DEConnectionDraggingGestureRecognizer_h
