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

@class DEValue;

@interface DEValueScrubbingGestureRecognizer : NSGestureRecognizer

D_INIT_AND_NEW_UNAVAILABLE

@property (nonatomic, assign) CFTimeInterval minimumPressDuration;
@property (nonatomic, assign) CGSize allowableMovement;

// Convenience when handling these, can set this. Will be cleared when gesture is -reset
@property (nonatomic, copy) DEValue *initialValue;

- (instancetype)initWithTarget:(id)target action:(SEL)action NS_DESIGNATED_INITIALIZER;
D_INIT_WITH_CODER_UNAVAILABLE

- (CGPoint)translationInView:(NSView *)view;
- (CGPoint)previousTranslationInView:(NSView *)view;
- (CGPoint)velocityInView:(NSView *)view;

@end
