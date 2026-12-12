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

#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

/// Base class for asynchronous NSOperations that properly manages
/// KVO for isExecuting/isFinished with thread-safe state transitions.
///
/// Subclasses should override -main (or -run) to perform async work,
/// and call -finish when the work is complete.
@interface DAsyncOperation : NSOperation

D_INIT_WITH_CODER_UNAVAILABLE

- (instancetype)init NS_DESIGNATED_INITIALIZER;

/// Call this when the async work is complete. Transitions the operation
/// to finished state and stops executing.
- (void)finish;

/// Override point for subclasses. Called from -start when the operation
/// has not been cancelled. Default implementation calls -run for
/// compatibility with subclasses that override -run instead.
- (void)main;

/// Alternative override point for subclasses. Called from the default
/// -main implementation.
- (void)run;

- (void)setExecuting:(BOOL)executing;
- (void)setFinished:(BOOL)finished;

@end

NS_ASSUME_NONNULL_END
