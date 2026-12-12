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

#import "DESoftKeyboardAnimator.h"

#import <diamond/foundation/bezier_functions.h>
#import <diamond/utils/math.h>

NS_ASSUME_NONNULL_BEGIN

@interface DESoftKeyboardAnimator ()
- (instancetype)initWithView:(NSView *)view
                      height:(CGFloat)height
               forPresenting:(BOOL)presenting NS_DESIGNATED_INITIALIZER;
@end

@implementation DESoftKeyboardAnimator {
  NSView *_view;
  CGFloat _height;
  BOOL _isPresenting;
  NSRect _initialFrame;
  diamond::engine::BezierCurve _curve;
  NSAnimationProgress _curveProgress;
}

- (instancetype)initWithView:(NSView *)view height:(CGFloat)height forPresenting:(BOOL)presenting
{
  // Overall this is not the same animation that iOS uses to present the keyboard because that one is private.
  // However by using a cubic bezier animation this is pretty close to the real one.
  // In this case NSAnimation does not support that kind of animation, so we run it as a linear animation
  // and we convert the linear progress to cubic bezier internally.
  self = [super initWithDuration:0.4 animationCurve:NSAnimationLinear];
  if (!self) {
    return nil;
  }
  _view = view;
  _isPresenting = presenting;
  _initialFrame = _view.frame;
  _height = height;
  _curveProgress = 0.;

  // These control points were given by @cslowik to get a close approximation of the iOS animation.
  _curve = {.controlPoint1 = {0.18, 0.}, .controlPoint2 = {0., 1.}};

  [self setAnimationBlockingMode:NSAnimationNonblocking];
  return self;
}

+ (instancetype)initForPresentingWithView:(NSView *)view andHeight:(CGFloat)height
{
  return [[self.class alloc] initWithView:view height:height forPresenting:YES];
}

+ (instancetype)initForDismissingWithView:(NSView *)view andHeight:(CGFloat)height
{
  return [[self.class alloc] initWithView:view height:height forPresenting:NO];
}

- (void)setCurrentProgress:(NSAnimationProgress)progress
{
  using namespace diamond::math;

  // evaluate the curve with the linear progress.
  auto p = _curve.resolve1DimensionalProgress(static_cast<double>(progress));
  _curveProgress = static_cast<NSAnimationProgress>(epsilonRound(epsilonRound(p, 0.), 1.0));

  [super setCurrentProgress:progress];
  const auto frame = _initialFrame;
  const CGFloat height = _isPresenting ? -_height : _height;
  const auto newFrame =
    NSMakeRect(frame.origin.x, frame.origin.y + (_curveProgress * height), frame.size.width, frame.size.height);
  [_view setFrame:newFrame];
}

- (float)currentValue
{
  const auto delta = _isPresenting ? _curveProgress * _height : _height - (_curveProgress * _height);
  return static_cast<float>(delta);
}

@end

NS_ASSUME_NONNULL_END
