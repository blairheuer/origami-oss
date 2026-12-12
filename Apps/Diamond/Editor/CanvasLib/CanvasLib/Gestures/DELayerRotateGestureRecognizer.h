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

#ifndef DE_DELayerRotateGestureRecognizer_h
#define DE_DELayerRotateGestureRecognizer_h

#import <AppKit/AppKit.h>
#import <Utils/DDefines.h>

/*
 * The rotation gesture recognizer is built for rotation from a drag handle in relation to origin of a layer.
 * NSGestureRecognizerStateBegan indicates that scaling has begun and NSGestureRecognizerStateChanged allows
 * you to see the continuous changes as the designer moves the control handle. NSGestureRecognizerStateEnded is
 * sent when the touch goes up.
 */
@interface DELayerRotateGestureRecognizer : NSGestureRecognizer

D_INIT_AND_NEW_UNAVAILABLE

@property (nonatomic, assign) CGPoint centerPoint;

@property (nonatomic, assign) CGRect initialFrame;

- (instancetype)initWithTarget:(id)target action:(SEL)action NS_DESIGNATED_INITIALIZER;
D_INIT_WITH_CODER_UNAVAILABLE

// Read this out to determine the current value
- (CGFloat)currentRotation;

@end

#endif // DE_DELayerRotateGestureRecognizer_h
