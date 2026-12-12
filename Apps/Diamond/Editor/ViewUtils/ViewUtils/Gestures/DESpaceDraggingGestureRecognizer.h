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
 * A gesture recognizer that enables space+drag panning of the graph view.
 *
 * When the space bar is held down and the user drags, this recognizer activates
 * to pan the view. It monitors keyboard events via a local event tap to track
 * whether the space bar is currently pressed.
 *
 * IMPORTANT: This recognizer is designed to ONLY be activated when the space bar
 * is down. The `gestureCanBeRecognized` method allows callers (e.g., DEPatchEditorView)
 * to check if the space bar is pressed before requiring other gestures to wait for
 * this one to fail. Without this check, other gesture recognizers would be blocked
 * indefinitely when space-drag is in NSGestureRecognizerStatePossible but space is not down,
 * which was a root cause of the zoom getting stuck bug.
 *
 * @see DEPatchEditorView::gestureRecognizer:shouldBeRequiredToFailByGestureRecognizer:
 */
@interface DESpaceDraggingGestureRecognizer : DELoggableGestureRecognizer

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithTarget:(id)target action:(SEL)action NS_DESIGNATED_INITIALIZER;
D_INIT_WITH_CODER_UNAVAILABLE

- (NSPoint)translationInView:(NSView *)view;

/**
 * Returns whether the gesture can currently be recognized (i.e., space bar is down).
 *
 * Use this method to conditionally require other gesture recognizers to wait for
 * this recognizer to fail. If space is not down, there's no need to delay other gestures.
 *
 * @return YES if the space bar is currently pressed, NO otherwise.
 */
- (BOOL)gestureCanBeRecognized;

@end
