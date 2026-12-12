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

#import <AppKit/AppKit.h>
#import <Utils/DDefines.h>

#import "DELoggableGestureRecognizer.h"

/**
 * A gesture recognizer that tracks simple mouse down/up events.
 *
 * This recognizer begins immediately on mouse down (NSGestureRecognizerStateBegan),
 * ignores mouse movement, and ends on mouse up (NSGestureRecognizerStateRecognized).
 *
 * IMPORTANT: This recognizer also fails immediately when a magnification (pinch-to-zoom)
 * gesture is detected. This is critical for preventing the recognizer from blocking
 * magnify events from propagating to the scroll view, which would cause zoom to get stuck
 * in NSGestureRecognizerStatePossible indefinitely.
 *
 * @see DEPatchPortView - Uses this recognizer for port selection
 * @see DEPatchEditorView - Uses this in conjunction with space-drag gesture
 */
@interface DESimpleMouseDownGestureRecognizer : DELoggableGestureRecognizer

D_INIT_AND_NEW_UNAVAILABLE

@end
