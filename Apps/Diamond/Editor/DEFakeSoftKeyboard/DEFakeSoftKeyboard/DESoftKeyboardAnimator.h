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

#import <Foundation/Foundation.h>

#import <AppKit/AppKit.h>

#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

/// Subclass of NSAnimation for handling the animation needed for the fake keyboard.
D_FINAL_CLASS
@interface DESoftKeyboardAnimator : NSAnimation
D_INIT_AND_NEW_UNAVAILABLE

// Instances are created through the factory methods below, which funnel into the designated
// initializer. The inherited NSAnimation initializers are not supported.
- (instancetype)initWithCoder:(NSCoder *)coder NS_UNAVAILABLE;
- (instancetype)initWithDuration:(NSTimeInterval)duration
                  animationCurve:(NSAnimationCurve)animationCurve NS_UNAVAILABLE;

// We need to pass the view that is being animated and the overall height of the keyboard
+ (instancetype)initForPresentingWithView:(NSView *)view andHeight:(CGFloat)height;
+ (instancetype)initForDismissingWithView:(NSView *)view andHeight:(CGFloat)height;

@end

NS_ASSUME_NONNULL_END
