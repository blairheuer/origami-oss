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

#import <DebugCore/DDebugMessage.h>

@protocol DDebugConsoleOutput;

NS_ASSUME_NONNULL_BEGIN

/**
 A utility logger that can be used in asynchronous debug operations. You can log messages from anywhere, and this logger will ensure
 they are recorded in sequence, and then you can flush this logger during a tick event in a debug operation to print the results to the console
 */
@interface DDebugAsyncLog : NSObject

/**
 This can be called at any time on any thread
 */
- (void)logWithType:(DDebugMessageType)type message:(NSString *)message, ... NS_FORMAT_FUNCTION(2, 3);

/**
 API to support the shared debug message object
 */
- (void)logMessage:(DDebugMessage *)message;

/**
 Helper to write a new line
 */
- (void)logNewLine;

/**
 This should be called from the -tickWithContext function on a debug command
 */
- (void)flushLogWithOutput:(id<DDebugConsoleOutput>)output;

@end

NS_ASSUME_NONNULL_END
