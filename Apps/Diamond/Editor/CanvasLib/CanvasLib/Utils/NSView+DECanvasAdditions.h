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

#ifndef DE_NSView_DECanvasAdditions_h
#define DE_NSView_DECanvasAdditions_h

#import <Cocoa/Cocoa.h>

@interface NSView (DECanvasAdditions)

/**
 Hit tests from self to find out what the event is over. If it's over certain views then the gesture is invalid

 @param event The event to check. This can usually come from the NSGestureRecognizer delegate callback
 @return YES if the gesture is valid, otherwise NO
 */
- (BOOL)canvasGestureIsValidForEvent:(NSEvent *)event;

@end

#endif // DE_NSView_DECanvasAdditions_h
