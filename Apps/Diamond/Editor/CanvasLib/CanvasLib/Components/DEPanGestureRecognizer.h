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

#ifndef DE_DEPanGestureRecognizer_h
#define DE_DEPanGestureRecognizer_h

#import <Cocoa/Cocoa.h>
#import <Utils/DDefines.h>
#import <ViewUtils/DELoggablePanGestureRecognizer.h>
#import <perflogger/c_api/qpl.h>

@interface DEPanGestureRecognizer : DELoggablePanGestureRecognizer

D_INIT_AND_NEW_UNAVAILABLE

/**
 * The time that the current event started in this recognizer. This is updated each time the gesture recognier
 * receives a new event, such as mouse down and mouse moved. This is useful for performance logging to get
 * the start time of an action. It uses QPLGetTimestamp().
 */
@property (nonatomic, readonly) QPLTimestamp currentFrameBeginTime;
@property (nonatomic, readonly) BOOL spaceDown;

// Whether or not this drag should immediately begin on mouseDown. Defaults to NO.
@property (nonatomic, assign) BOOL beginsOnMouseDown;

// The current zoom level of the canvas. Used to convert drag thresholds to raw pixels values as opposed to artboard units. Defaults to 1.
@property (nonatomic, assign) CGFloat zoom;

- (instancetype)initWithTarget:(id)target action:(SEL)action NS_DESIGNATED_INITIALIZER;
D_INIT_WITH_CODER_UNAVAILABLE

@end

#endif // DE_DEPanGestureRecognizer_h
