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

#import <TargetConditionals.h>

#if !TARGET_OS_IPHONE

#import <Cocoa/Cocoa.h>

NS_ASSUME_NONNULL_BEGIN

@interface NSEvent (DAdditions)

/**
 Whether the option key is pressed in this event
 */
@property (nonatomic, readonly) BOOL optionIsDown;

/**
 Whether the control key is pressed in this event
 */
@property (nonatomic, readonly) BOOL controlIsDown;

/**
 Whether the command key is pressed in this event
 */
@property (nonatomic, readonly) BOOL commandIsDown;

/**
 Whether the shift key is pressed in this event
 */
@property (nonatomic, readonly) BOOL shiftIsDown;

/**
 Whether the caps lock  key is pressed in this event
 */
@property (nonatomic, readonly) BOOL capsLockIsDown;

@end

NS_ASSUME_NONNULL_END

#endif
