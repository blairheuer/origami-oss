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

#import "DAsyncOperation.h"

NS_ASSUME_NONNULL_BEGIN

@implementation DAsyncOperation {
  BOOL _finished;
  BOOL _executing;
}

- (instancetype)init
{
  self = [super init];
  if (!self) {
    return nil;
  }
  _executing = NO;
  _finished = NO;
  return self;
}

- (BOOL)isAsynchronous
{
  return YES;
}

- (BOOL)isExecuting
{
  @synchronized(self) {
    return _executing;
  }
}

- (void)setExecuting:(BOOL)executing
{
  @synchronized(self) {
    if (_executing == executing) {
      return;
    }

    [self willChangeValueForKey:@"isExecuting"];
    _executing = executing;
    [self didChangeValueForKey:@"isExecuting"];
  }
}

- (BOOL)isFinished
{
  @synchronized(self) {
    return _finished;
  }
}

- (void)setFinished:(BOOL)finished
{
  @synchronized(self) {
    if (_finished == finished) {
      return;
    }

    [self willChangeValueForKey:@"isFinished"];
    _finished = finished;
    [self didChangeValueForKey:@"isFinished"];
  }

  if (finished) {
    [self setExecuting:NO];
  }
}

- (void)start
{
  [self setExecuting:YES];
  if (self.isCancelled) {
    [self finish];
    return;
  }
  [self main];
}

- (void)main
{
  [self run];
}

- (void)run
{
}

- (void)finish
{
  [self setFinished:YES];
}

- (void)cancel
{
  [super cancel];
  [self finish];
}

@end

NS_ASSUME_NONNULL_END
