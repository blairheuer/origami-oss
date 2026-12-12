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

#import "DEAnimationSpringSolver.h"

#import <DEReportObjC/DEReportObjC.h>
#import <diamond/foundation/dmath.h>
#import <diamond/foundation/spring_solver.h>

using namespace diamond::engine;

@implementation DEAnimationSpringSolver {
  std::optional<SpringSolver<FloatVec2>> _springSolver;
  // Spring params
  CGFloat _mass;
  CGFloat _tension;
  CGFloat _friction;
  CGSize _velocity;
  CGFloat _fps;
  // Runtime state
  NSTimeInterval _time;
  // Keep track of our current value as we simulate
  FloatVec2 _lastPValue;
}

- (instancetype)initWithInitialVelocity:(CGSize)initialVelocity
{
  return [self initWithMass:1.f tension:130.5f friction:18.85f fps:60.f initialVelocity:initialVelocity];
}

- (instancetype)initWithMass:(CGFloat)mass
                     tension:(CGFloat)tension
                    friction:(CGFloat)friction
                         fps:(CGFloat)fps
             initialVelocity:(CGSize)initialVelocity
{
  self = [super init];
  if (!self) {
    return nil;
  }
  _fps = fps;
  _mass = mass;
  _tension = tension;
  _friction = friction;
  _velocity = initialVelocity;
  _springSolver = SpringSolver<FloatVec2>(_tension, _friction, _mass);
  return self;
}

template <typename T> static inline bool valueEqual(T a, T b)
{
  return lt(diamond::engine::abs(a - b), 0.00001);
}

- (CGPoint)stepSimulation
{
  if (!_springSolver.has_value()) {
    DEReportMustFix(@"Failed to find a valid spring solver instance");
    return CGPointZero;
  }
  auto solver = _springSolver.value();
  NSTimeInterval deltaTime = 1 / _fps;
  _time += deltaTime;
  // Solve our spring
  SSState<FloatVec2> state;
  state.p = {1.f - _lastPValue.x, 1.f - _lastPValue.y};
  state.v = {_velocity.width, _velocity.height};
  solver.advance(state, _time, deltaTime);
  // Stolen from SpringAnimationPatch.cpp
  auto computeVal = [](Float t, Float v) {
    Float r = t - v;
    if (isnan(r) || isinf(r)) {
      r = t;
    }
    return r;
  };
  // Update our internal state after simulation
  _lastPValue = {
    computeVal(1, state.p.x),
    computeVal(1, state.p.y),
  };
  _velocity = {killNaNs(state.v.x), killNaNs(state.v.y)};
  return {_lastPValue.x, _lastPValue.y};
}

- (BOOL)isSpringStable
{
  // Ensure our velocity (both x and y) are *basically* 0 and ensure
  // our value is close enough to 1 (our fixed end value)
  static const Float velocityTolerance = 0.001;
  return diamond::engine::abs(_velocity.width) < velocityTolerance &&
    diamond::engine::abs(_velocity.height) < velocityTolerance && valueEqual(_lastPValue, {1.f, 1.f});
}

@end
