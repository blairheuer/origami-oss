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

#import <DebugCore/DDebugCommandDefinition.h>
#import <DebugCore/DDebugCommandMenu.h>
#import <DebugCore/DDebugConsoleOutput.h>
#import <DebugCore/DDebugExecutionContext.h>
#import <DebugCore/DDebugSession.h>

@class NSView;

NS_ASSUME_NONNULL_BEGIN

/**
 Specifies what should happen after a debug command has ticked.

 - DDebugCommandActionContinue: The debug command should continue and will receive another tick next runloop tick
 - DDebugCommandActionTerminate: The debug command has finished and will be terminated.
 */
typedef NS_ENUM(NSUInteger, DDebugCommandAction) {
  DDebugCommandActionContinue,
  DDebugCommandActionTerminate,

  /**
   Continuous operations can return this to wait for input from the console. Once the user enters text
   the debug command will get a callback and execution will continue. The program pauses while waiting for input.
   If you have a custom view and return this then an exception will be thrown
   */
  DDebugCommandActionWaitForTextInput,

  /**
   This acts the same as DDebugCommandActionContinue. Unlike text input, this will continue to tick the continuous update block and also
   allow the debug command a chance to ready key events. This can be useful for keyboard input for things like cursors.
   Once DDebugCommandActionWaitForKeyInput is returned it can only be cancelled by terminating or returning DDebugCommandActionWaitForTextInput.
   This means your state should keep track across both the tickWithContext callback and the handleKeyInput callback.
   */
  DDebugCommandActionWaitForKeyInput,
};

typedef NS_ENUM(NSUInteger, DDebugCommandTerminateReason) {
  /** If the command is killed by returning DDebugCommandActionTerminate then this will be the reason */
  DDebugCommandTerminateReasonCommandInitiated,

  /** If the command is killed with ctrl+c then this is the reason */
  DDebugCommandTerminateReasonForced,
};

/**
 The base class for a command. A command is kind of like a little app running inside of Origami. It is part of the responder chain for the debug window
 and can render text or a custom view. Debug commands are ticked with every run loop tick so they can provide constant output based on what's happening in Origami.

 Debug commands are passed a context, which can be used to read arguments and info about the current application state and they are also passed an output buffer.
 For text based commands the output buffer can be used directly, but there is also methods to provide a custom view should the command wish to do custom output
 */
@interface DDebugCommand : NSObject

#pragma mark - Definition

/**
 Implement this to describe how the command is invoked and what arguments are valid

 @return A command definition object describing the command and how to invoke it with arguments
 */
+ (DDebugCommandDefinition *)commandDefinition;

#pragma mark - Lifecycle

/**
 This is the main entry point for a debug command. This will be invoked first to let the command run or setup for run-loop based ticks. It's ok to not override this if all your logic is in -tickWithContext
 and by default this just returns DDebugCommandActionContinue to keep the command running.

 @param context The execution context
 @param output The output buffer
 @return An action indicating if the operation should continue running or if it has finished. If this returns DDebugCommandActionContinue (or requests text input) then the -tickWithContext: will be called
 */
- (DDebugCommandAction)runWithContext:(id<DDebugExecutionContext>)context output:(id<DDebugConsoleOutput>)output;

/**
 If -runWithContext doesn't terminate then this method will be called. This method will continue to be called unless it returns DDebugCommandActionTerminate. This must be overridden if -runWithContext doesn't terminate

 @param context The execution context
 @param output The output buffer
 @return An action indicating if the operation should continue running or if it has finished. If this returns DDebugCommandActionTerminate then -terminateWithReason:context:output: will be called
 */
- (DDebugCommandAction)tickWithContext:(id<DDebugExecutionContext>)context output:(id<DDebugConsoleOutput>)output;

/**
 Called after input is entered. To trigger input, you need to be a continuous operation and return
 DDebugCommandActionWaitForTextInput from either -tickWithContext or this method, for subsequent inputs
 */
- (DDebugCommandAction)readInput:(NSString *)input
                         context:(id<DDebugExecutionContext>)context
                          output:(id<DDebugConsoleOutput>)output;

/**
 This gets called after the command returns DDebugCommandActionWaitForKeyInput and a key is pressed.
 Return DDebugCommandActionWaitForKeyInput to keep monitoring for more keys
 */
- (DDebugCommandAction)handleKeyInput:(NSEvent *)event
                              context:(id<DDebugExecutionContext>)context
                               output:(id<DDebugConsoleOutput>)output;

/**
 This method will be called right before the command finishes execution. This is usually triggered by returning DDebugCommandActionTerminate from either -runWithContext or -tickWithContext

 @param reason The reason why this command was terminated, can be useful for statistics
 @param context The execution context
 @param output The output buffer
 */
- (void)terminateWithReason:(DDebugCommandTerminateReason)reason
                    context:(id<DDebugExecutionContext>)context
                     output:(id<DDebugConsoleOutput>)output;

#pragma mark - Custom Output

/**
 This will be called before -runWithContext:output: to allow the command to create a custom output view if required.
 The default implementation of this just no-ops
 */
- (void)prepareCustomOutputViewWithContext:(id<DDebugExecutionContext>)context;

/**
 Return a view instance here if you want to provide a custom output view for this debug command.

 @return The view to use as custom output for the command
 */
- (nullable NSView *)customOutputView;

@end

NS_ASSUME_NONNULL_END
