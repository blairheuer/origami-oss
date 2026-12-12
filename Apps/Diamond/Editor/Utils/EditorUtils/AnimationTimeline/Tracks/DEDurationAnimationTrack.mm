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

#import "DEDurationAnimationTrack.h"

#import <EditorUtils/DEAnimationInterpolator.h>
#import <EditorUtils/DEAnimationTimingFunction.h>
#import <diamond/foundation/dmath.h>
#import <diamond/utils/math.h>

@implementation DEDurationAnimationTrack {
  id _from;
  id _to;
  id _current;
  NSTimeInterval _duration;
  NSTimeInterval _startTime;
  NSTimeInterval _currentTime;
  double _lastProgress;
  id<DEAnimationInterpolator> _interpolator;
  id<DEAnimationTimingFunction> _timingFn;
}

- (instancetype)initWithFromValue:(id)fromValue
                          toValue:(id)toValue
                         duration:(NSTimeInterval)duration
                   timingFunction:(id<DEAnimationTimingFunction>)timingFunction
                     interpolator:(id<DEAnimationInterpolator>)interpolator
{
  self = [super init];
  if (!self) {
    return nil;
  }
  _from = fromValue;
  _to = toValue;
  _duration = duration;
  _timingFn = timingFunction;
  _interpolator = interpolator;
  return self;
}

- (void)tick
{
  if (diamond::math::FloatIsZero(_startTime)) {
    _startTime = NSDate.timeIntervalSinceReferenceDate;
    _currentTime = _startTime;
  }
  NSTimeInterval deltaTime = 1 / 60.f;
  _currentTime += deltaTime;
  // Work out time as a percentage
  CGFloat progress = ((_currentTime - _startTime) / _duration);
  // Pass through our timing function
  progress = diamond::engine::clamp([_timingFn timingForCurrentTime:progress], 0, 1);
  _lastProgress = progress;
  // Interpolate our value
  _current = [_interpolator interpolateValue:_from to:_to atTime:progress];
}

- (id)fromValue
{
  return _from;
}

- (id)toValue
{
  return _to;
}

- (void)setToValue:(id)toValue
{
  _to = toValue;
}

- (nullable id)currentValue
{
  return _current;
}

- (BOOL)isFinished
{
  return diamond::math::FloatsEqual(static_cast<float>(_lastProgress), 1.f);
}

@end
