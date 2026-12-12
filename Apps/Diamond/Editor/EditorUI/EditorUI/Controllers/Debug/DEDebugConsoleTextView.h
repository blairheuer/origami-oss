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

NS_ASSUME_NONNULL_BEGIN

@protocol DEDebugConsoleTextViewCommandDelegate;
@class DDebugCommand;
@class DDebugConsoleOutputController;

/**
 Special text view that acts like a console, doing things such as preventing the cursor from being
 moved around and keeping track of internal command history
 */
@interface DEDebugConsoleTextView : NSTextView

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithFrame:(CGRect)frame
              commandDelegate:(id<DEDebugConsoleTextViewCommandDelegate>)commandDelegate NS_DESIGNATED_INITIALIZER;
D_INIT_WITH_CODER_UNAVAILABLE
- (instancetype)initWithFrame:(CGRect)frame textContainer:(nullable NSTextContainer *)textContainer NS_UNAVAILABLE;

/**
 This is used to keep track of internal state so that the console can handle both text input during a command
 and for entering commands to run. This should be set to `nil` when the command terminates
 */
@property (nullable, nonatomic, strong) DDebugCommand *activeCommand;

/**
 This should be used to interface with the console
 */
@property (nonatomic, readonly, strong) DDebugConsoleOutputController *outputController;

@end

@protocol DEDebugConsoleTextViewCommandDelegate <NSObject>

/**
 If activeCommand is `nil` then this will be called whenever enter is pressed with an active command buffer (non empty line)
 */
- (void)debugConsoleTextView:(DEDebugConsoleTextView *)textView shouldRunCommand:(NSString *)commandBuffer;

/**
 If activeCommand is not `nil` then this will be called whenever enter is pressed and the result should be routed back to the command
 */
- (void)debugConsoleTextView:(DEDebugConsoleTextView *)textView didEnterText:(NSString *)commandBuffer;

/**
 Forwarded for when ctrl+c is pressed
 */
- (void)debugConsoleTextViewTerminateActiveCommand:(DEDebugConsoleTextView *)textView;

@end

NS_ASSUME_NONNULL_END
