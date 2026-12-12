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

#import "DRTouchInputMerger.h"

#import <Renderer/DRAbstractTouch.h>

@implementation DRTouchInputMerger {
  BOOL _touchesShouldEnd;
  NSArray<DRAbstractTouch *> *_touches;
  NSArray<DRAbstractTouch *> *_sentTouches;
}

- (void)setHostTouches:(NSArray<DRAbstractTouch *> *)hostTouches
{
  _hostTouches = [hostTouches copy];
  [self updateMergedTouches];
}

- (void)setNativeViewTouches:(NSArray<DRAbstractTouch *> *)nativeViewTouches
{
  _nativeViewTouches = [nativeViewTouches copy];
  [self updateMergedTouches];
}

- (void)updateMergedTouches
{
  NSMutableArray<DRAbstractTouch *> *const mergedTouches =
    [NSMutableArray arrayWithCapacity:_hostTouches.count + _nativeViewTouches.count];
  NSMutableDictionary<NSNumber *, NSNumber *> *const indexesByIdentifier =
    [NSMutableDictionary dictionaryWithCapacity:mergedTouches.count];

  for (DRAbstractTouch *const touch in _hostTouches) {
    indexesByIdentifier[@(touch.identifier)] = @(mergedTouches.count);
    [mergedTouches addObject:touch];
  }
  for (DRAbstractTouch *const touch in _nativeViewTouches) {
    NSNumber *const existingIndex = indexesByIdentifier[@(touch.identifier)];
    if (existingIndex != nil) {
      mergedTouches[existingIndex.unsignedIntegerValue] = touch;
    } else {
      indexesByIdentifier[@(touch.identifier)] = @(mergedTouches.count);
      [mergedTouches addObject:touch];
    }
  }

  if (mergedTouches.count > 0) {
    _touches = [mergedTouches copy];
    _touchesShouldEnd = NO;
  } else if (_touches.count > 0) {
    _touchesShouldEnd = YES;
  }
}

- (NSArray<DRAbstractTouch *> *)getAndMarkTouchesAsSent
{
  NSArray<DRAbstractTouch *> *touches = _touches;
  // A touch that begins and ends between frames remains visible for one frame before the empty state is emitted.
  if (_touchesShouldEnd) {
    if (touches == _sentTouches) {
      touches = @[];
    }
    _touches = @[];
    _touchesShouldEnd = NO;
  }
  if (touches == nil) {
    touches = @[];
  }
  _sentTouches = touches;
  return touches;
}

@end
