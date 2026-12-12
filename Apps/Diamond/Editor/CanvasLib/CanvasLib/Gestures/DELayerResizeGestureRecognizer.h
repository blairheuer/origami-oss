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

#ifndef DE_DELayerResizeGestureRecognizer_h
#define DE_DELayerResizeGestureRecognizer_h

#import <AppKit/AppKit.h>
#import <Utils/DDefines.h>

/*
 * The scale gesture recognizer is built for resizing from a drag handle in relation to origin of a layer.
 * NSGestureRecognizerStateBegan indicates that resizing has begun and NSGestureRecognizerStateChanged allows
 * you to see the continuous changes as the designer moves the control handle. NSGestureRecognizerStateEnded is
 * sent when the touch goes up.
 */
@interface DELayerResizeGestureRecognizer : NSPanGestureRecognizer

D_INIT_AND_NEW_UNAVAILABLE

@property (nonatomic, assign) CGPoint centerPoint;

// Frame in the window coordinate system
@property (nonatomic, assign) CGRect initialFrame;

// In Top-down coordinates from center
@property (nonatomic, assign) CGPoint direction;

// Just gives us access to the raw size change of the gesture (either + or -)
@property (nonatomic, assign) CGSize sizeOffset;

/// The scale by which to adjust the magnitude/size of the resize.
@property (nonatomic, assign) CGFloat zoomScale;

// Get whether the resize gesture should resize while
// maintaining aspect ratio
@property (nonatomic, readonly) BOOL maintainAspectRatio;

// Read this out to determine the current frame in window coordinates
- (CGRect)currentFrame;

// Read this out to determine the current frame, maintaining aspect ratio, in window coordinates
- (CGRect)currentAspectRatioFrame;

- (instancetype)initWithTarget:(id)target action:(SEL)action NS_DESIGNATED_INITIALIZER;
D_INIT_WITH_CODER_UNAVAILABLE

@end

#endif // DE_DELayerResizeGestureRecognizer_h
