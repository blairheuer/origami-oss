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

#import "DEAnimationDriver.h"

#import <EditorUtils/DEAnimationTimeline.h>
#import <Utils/DESafeAccess.h>

@implementation DEAnimationDriver {
  NSMutableDictionary<id, DEAnimationTimeline *> *_timelines;
  BOOL _finished;
}

- (instancetype)init
{
  self = [super init];
  if (!self) {
    return nil;
  }
  _autoRemoveFinishedTimelines = YES;
  _timelines = [NSMutableDictionary new];
  return self;
}

- (void)addTimeline:(DEAnimationTimeline *)timeline forIdentifier:(id)identifier
{
  _timelines[identifier] = timeline;
  // Adding a timeline resets this so we will re-call our block as needed
  _finished = NO;
}

- (id)objectForKeyedSubscript:(id)key
{
  return _timelines[key];
}

- (void)removeTimeline:(id)identifier
{
  [_timelines removeObjectForKey:identifier];
}

- (void)removeAllTimelines
{
  [_timelines removeAllObjects];
}

/// This doesn't have an internal timer, you still need to tick it
- (void)tickWithUpdateBlock:(void (^NS_NOESCAPE)(id, DEAnimationTimeline *))updateBlock
{
  NSMutableArray<id> *const keysToRemove = [NSMutableArray new];
  BOOL allTimelinesFinished = YES;
  for (id key in _timelines) {
    DEAnimationTimeline *const tl = _timelines[key];
    [tl tick];
    DESafeCallBlock(updateBlock, key, tl);
    if (tl.isDone) {
      [keysToRemove addObject:key];
    } else {
      allTimelinesFinished = NO;
    }
  }
  // Remove done timelines if needed
  if (_autoRemoveFinishedTimelines) {
    [_timelines removeObjectsForKeys:keysToRemove];
  }
  // Notify we're done if needed
  if (allTimelinesFinished && !_finished) {
    _finished = YES;
    DESafeCallBlock(_animationFinishedBlock);
  }
}

@end
