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

NS_ASSUME_NONNULL_BEGIN

@protocol DENotificationStyleViewDelegate;

@interface DENotificationStyleView : DEView <NSGestureRecognizerDelegate>

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithDelegate:(id<DENotificationStyleViewDelegate>)delegate
                           title:(NSString *)title
                     description:(nullable NSString *)description
                       topButton:(NSString *)topButton
                    bottomButton:(NSString *)bottomButton
                            icon:(NSImage *)image
                       iconColor:(nullable NSColor *)iconColor NS_DESIGNATED_INITIALIZER;
D_INIT_WITH_CODER_AND_FRAME_UNAVAILABLE

// Updates the frame of the status view to fit within the lower center of the parent frame (editor).
- (void)centerLowerFrameBasedOnParentFrame:(CGRect)parentFrame;

@end

@protocol DENotificationStyleViewDelegate <NSObject>

- (void)topButtonClicked;

- (void)bottomButtonClicked;

@end

NS_ASSUME_NONNULL_END
