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

#import "DEAnimationTimeline.h"

@implementation DEAnimationTimeline {
  NSUInteger _frame;
  NSMutableDictionary<NSString *, id<DEAnimationTrack>> *_animationTracks;
}

- (instancetype)init
{
  self = [super init];
  if (!self) {
    return nil;
  }
  _frame = 0;
  _animationTracks = [NSMutableDictionary new];
  return self;
}

- (nullable id<DEAnimationTrack>)objectForKeyedSubscript:(id)key
{
  return _animationTracks[key];
}

- (void)setObject:(id<DEAnimationTrack>)obj forKeyedSubscript:(id)key
{
  _animationTracks[key] = obj;
}

- (NSUInteger)tick
{
  _frame++;
  // Tick all our tracks
  for (id<DEAnimationTrack> track in _animationTracks.allValues) {
    [track tick];
  }
  return _frame;
}

- (BOOL)isDone
{
  // Check if all our tracks are done
  for (id<DEAnimationTrack> track in _animationTracks.allValues) {
    if (![track isFinished]) {
      return NO;
    }
  }
  return YES;
}

@end
