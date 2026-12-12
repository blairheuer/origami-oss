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

#import <Common/DPlatformDefines.h>
#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

/// This class reports the animation and size of the soft keyboard on iOS.
D_FINAL_CLASS
@interface DVSoftKeyboardAnimator : NSObject
D_INIT_AND_NEW_UNAVAILABLE

+ (instancetype)animatorWithView:(DRView *)view;

/// The current height of the keyboard, this is not a discrete value, this is meant to convey the animation while it's being presented or dismissed.
@property (nonatomic, readonly) CGFloat currentKeyboardHeight;

// Same as currentKeyboardHeight but normalized [0-1]
@property (nonatomic, readonly) CGFloat progress;
@property (nonatomic, readonly) BOOL keyboardIsTransitioning;

@end

NS_ASSUME_NONNULL_END
