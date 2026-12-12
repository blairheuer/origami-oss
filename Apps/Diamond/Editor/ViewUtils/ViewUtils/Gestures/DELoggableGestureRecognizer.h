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

#import "DEGestureLogging.h"

NS_ASSUME_NONNULL_BEGIN

/**
 GestureRecognizer subclass of NSGestureRecognizer with logging support.
 Subclass this for any gesture recognizer that extends NSGestureRecognizer.
 */
@interface DELoggableGestureRecognizer : NSGestureRecognizer

D_INIT_AND_NEW_UNAVAILABLE

DE_GESTURE_LOGGING_INTERFACE

@end

NS_ASSUME_NONNULL_END
