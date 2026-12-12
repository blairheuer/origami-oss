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

#import "DDebugCommand.h"

@implementation DDebugCommand

+ (DDebugCommandDefinition *)commandDefinition
{
  return nil;
}

- (DDebugCommandAction)runWithContext:(id<DDebugExecutionContext>)context output:(id<DDebugConsoleOutput>)output
{
  return DDebugCommandActionContinue;
}

- (DDebugCommandAction)tickWithContext:(id<DDebugExecutionContext>)context output:(id<DDebugConsoleOutput>)output
{
  [output writeError:@"-tickWithContext:output: should be overridden by the debug command subclass"];
  return DDebugCommandActionTerminate;
}

- (DDebugCommandAction)readInput:(NSString *)input
                         context:(id<DDebugExecutionContext>)context
                          output:(id<DDebugConsoleOutput>)output
{
  // If this isn't overridden we should just terminate
  return DDebugCommandActionTerminate;
}

- (DDebugCommandAction)handleKeyInput:(NSEvent *)event
                              context:(id<DDebugExecutionContext>)context
                               output:(id<DDebugConsoleOutput>)output
{
  // If this isn't overridden we should just terminate
  return DDebugCommandActionTerminate;
}

- (void)terminateWithReason:(DDebugCommandTerminateReason)reason
                    context:(id<DDebugExecutionContext>)context
                     output:(id<DDebugConsoleOutput>)output
{
}

- (void)prepareCustomOutputViewWithContext:(id<DDebugExecutionContext>)context
{
}

- (NSView *)customOutputView
{
  return nil;
}

@end
