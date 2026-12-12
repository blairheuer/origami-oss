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

#import "DEWeakTimerTargetProxy.h"

@interface DEWeakTimerTargetProxy () {
  __weak id _target;
  SEL _selector;
}
@end

@implementation DEWeakTimerTargetProxy

- (instancetype)initWithTarget:(id)target selector:(SEL)sel
{
  self = [super init];
  if (!self) {
    return nil;
  }

  _target = target;
  _selector = sel;

  return self;
}

- (void)timerFired:(NSTimer *)sender
{
  if (_target) {
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Warc-performSelector-leaks"
    [_target performSelector:_selector withObject:sender];
#pragma clang diagnostic pop
  } else {
    [sender invalidate];
  }
}

@end
