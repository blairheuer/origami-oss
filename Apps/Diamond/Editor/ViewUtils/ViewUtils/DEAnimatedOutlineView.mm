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

#import "DEAnimatedOutlineView.h"

#import <QuartzCore/QuartzCore.h>

#import <OrigamiStyles/DEColor.h>
#import <OrigamiStyles/NSColor+DEColors.h>
#import <Utils/DSetterDefines.h>
#import <Utils/NSArray+DAdditions.h>

// The width of the marching ant border, points
static const CGFloat kAnimatedOutlineBorderWidth = 2.f;
// The amount to inset the border by so the path won't be clipped
static const CGFloat kAnimatedOutlineBorderInset = kAnimatedOutlineBorderWidth * 2;
// The corner radius of the marching ant border, points
static const CGFloat kAnimatedOutlineBorderRadius = 8.f;
// The amount of padding to provide between the border and the content rect, in points
static const CGFloat kAnimatedOutlineContentPadding = 5.f;

@interface DEAnimatedOutlineView () <CAAnimationDelegate, CALayerDelegate>
@end

@implementation DEAnimatedOutlineView {
  DEAnimatedOutlineStyle _style;
  // The shape layer that draws the marching ant border.
  // May or may not become a mask of the gradient layer, depending on DEAnimatedOutlineStyle
  CAShapeLayer *_borderShape;
  // Only used for DEAnimatedOutlineStyleAISuggestedPatch
  CAGradientLayer *_maskGradient;
  // Keeps track of which colors we need to animate to next
  NSUInteger _gradientAnimationPhase;
  // When the size changes, we need to calculate this so that dashed line spaces correctly
  CGFloat _lineDashSpacing;
}

- (instancetype)initWithStyle:(DEAnimatedOutlineStyle)style
{
  self = [super initWithFrame:CGRectZero];
  if (self) {
    _style = style;
    _borderLineLength = 20;
    _borderLineDesiredSpacing = 5;
    [self _configureOutlineViewWithStyle:style];
  }
  return self;
}

- (NSView *)hitTest:(NSPoint)point
{
  return nil;
}

- (void)setBorderLineLength:(CGFloat)borderLineLength
{
  _borderLineLength = borderLineLength;
  [self _updateMarchingAntOutlineAnimation];
}

- (void)setBorderLineDesiredSpacing:(CGFloat)borderLineDesiredSpacing
{
  _borderLineDesiredSpacing = borderLineDesiredSpacing;
  [self _updateMarchingAntOutlineAnimation];
}

- (NSArray<id /* CGColorRef */> *)_toCGColors:(NSArray<NSColor *> *)colors
{
  return [colors map:^id _Nullable(NSColor *_Nonnull obj) {
    return (id)obj.CGColor;
  }];
}

- (void)updateStyle:(DEAnimatedOutlineStyle)style
{
  DSetterReturnIfSameValue(_style, style);
  [_borderShape removeFromSuperlayer];
  [_maskGradient removeFromSuperlayer];
  _borderShape = nil;
  _maskGradient = nil;
  _style = style;
  [self _configureOutlineViewWithStyle:style];
  [self _startAnimatingOutlineView];
  [self setNeedsDisplay];
}

- (void)_configureOutlineViewWithStyle:(DEAnimatedOutlineStyle)style
{
  _borderShape = [CAShapeLayer new];
  _borderShape.delegate = self;
  _borderShape.fillColor = [NSColor clearColor].CGColor;
  _borderShape.masksToBounds = NO;
  _borderShape.lineCap = kCALineCapRound;
  _borderShape.lineWidth = 2;

  if (_style == DEAnimatedOutlineStyleAISuggestedPatch) {
    // Create our gradient and use the border as a mask layer
    _maskGradient = [CAGradientLayer new];
    _maskGradient.delegate = self;
    // Make a horizontal gradient (we will animate the colors)
    _maskGradient.startPoint = {0, 0.5};
    _maskGradient.endPoint = {1, 0.5};
    _maskGradient.locations = @[ @0, @0.5, @1 ];
    _maskGradient.mask = _borderShape;
    [self.layer addSublayer:_maskGradient];
  } else {
    // Add the border directly as a sublayer
    [self.layer addSublayer:_borderShape];
  }
}

#pragma mark - Layout/Sizing

- (CGRect)_borderedRectForContainedRect:(CGRect)frame
{
  return CGRectInset(frame, -kAnimatedOutlineContentPadding, -kAnimatedOutlineContentPadding);
}

- (void)setFrameToBorderFrame:(CGRect)frame
{
  self.frame = [self _borderedRectForContainedRect:frame];
}

- (void)sizeToFitBorderedSize:(CGSize)size
{
  CGRect frame = self.frame;
  frame.size = [self _borderedRectForContainedRect:{.size = size}].size;
}

- (void)viewWillMoveToSuperview:(NSView *)newSuperview
{
  if (newSuperview) {
    [self _startAnimatingOutlineView];
  } else {
    [self _stopAnimatingOutlineView];
  }
}

- (void)layout
{
  [super layout];
  // Adjust some properties so we stay consistent during resizing
  const CGRect pathRect = {
    {kAnimatedOutlineBorderWidth, kAnimatedOutlineBorderWidth},
    {self.bounds.size.width - kAnimatedOutlineBorderInset, self.bounds.size.height - kAnimatedOutlineBorderInset}};
  CGPathRef borderPath =
    CGPathCreateWithRoundedRect(pathRect, kAnimatedOutlineBorderRadius, kAnimatedOutlineBorderRadius, nil);
  _borderShape.path = borderPath;
  CGPathRelease(borderPath);
  // Adjust our gradient if needed as well
  if (_style == DEAnimatedOutlineStyleAISuggestedPatch) {
    _maskGradient.frame = self.bounds;
  }
  // Make sure we update our marching border in case our size has changed
  [self _updateMarchingAntOutlineAnimation];
}

- (BOOL)wantsUpdateLayer
{
  return YES;
}

- (void)updateLayer
{
  if (_style == DEAnimatedOutlineStyleAISuggestedPatch) {
    _borderShape.strokeColor = [NSColor deNormalPatchOutlineBorderColor].CGColor;
    _maskGradient.colors = [self _toCGColors:[NSColor deCopilotGradientColors]];
  } else {
    _borderShape.strokeColor = deColorOr([DEColor strokeBorder], [NSColor deNormalPatchOutlineBorderColor]).CGColor;
  }
}

#pragma mark - CALayerDelegate

+ (nullable id<CAAction>)actionForLayer:(CALayer *)layer forKey:(NSString *)event
{
  // Prevent implicit animations such as when we resize our layers
  return nil;
}

#pragma mark - Animations

- (void)_startAnimatingOutlineView
{
  // Call this first to clean up any lingering animations
  [self _stopAnimatingOutlineView];
  [self _updateMarchingAntOutlineAnimation];

  if (_style == DEAnimatedOutlineStyleAISuggestedPatch) {
    // Start animating our gradient layer too
    // Here, we want to animate all the gradient colors between 3 colors
    // but they all start at a different part in the sequence so we get a moving effect
    _gradientAnimationPhase = 0;
    [self _animateToNextPoint];
  }
}

- (void)_updateMarchingAntOutlineAnimation
{
  NSString *const animationKey = @"lineDashPhase";
  [_borderShape removeAnimationForKey:animationKey];
  // Adjust the spacing of the dashed border to ensure we can render a perfect border without gaps
  const CGFloat lineLength = self.borderLineLength;
  const CGFloat lengthAndSpacing = lineLength + _borderLineDesiredSpacing;
  // Work out the perimiter of the path, with border radius being accounted for
  CGFloat pathLength = ((self.bounds.size.width - kAnimatedOutlineBorderInset) * 2) +
    ((self.bounds.size.height - kAnimatedOutlineBorderInset) * 2) - (8 * kAnimatedOutlineBorderRadius) +
    (2 * M_PI * kAnimatedOutlineBorderRadius);
  // Work out our optimal number of segments with our desired spacing
  CGFloat segments = floor(pathLength / lengthAndSpacing);
  // Now we want to adjust the spacing such that pathLength / lengthAndSpacing = segments without rounding
  CGFloat totalForSegment = pathLength / segments;
  _lineDashSpacing = totalForSegment - lineLength;
  _borderShape.lineDashPattern = @[ @(lineLength), @(_lineDashSpacing) ];

  // Add the animation after re-calculating the dash properties
  CABasicAnimation *march = [CABasicAnimation animationWithKeyPath:animationKey];
  march.fromValue = @(lineLength + _lineDashSpacing);
  march.duration = 1.2;
  march.repeatCount = CGFLOAT_MAX;
  [_borderShape addAnimation:march forKey:@"marchAnimation"];
}

- (NSUInteger)_wrapAnimationPhase:(NSInteger)animationPhase toLength:(NSUInteger)length
{
  const NSInteger result = animationPhase % (NSInteger)length;
  if (result < 0) {
    return length + result;
  }
  return result;
}

- (CGPoint)_startValueForPhase:(NSUInteger)phaseInt
{
  phaseInt = [self _wrapAnimationPhase:phaseInt toLength:4];
  switch (phaseInt) {
    case 0:
      return CGPointZero;
    case 1:
      return {1, 0};
    case 2:
      return {1, 1};
    case 3:
      return {0, 1};
    default:
      return CGPointZero;
  }
}

- (CGPoint)_endValueForPhase:(NSUInteger)phaseInt
{
  phaseInt = [self _wrapAnimationPhase:phaseInt toLength:4];
  switch (phaseInt) {
    case 0:
      return {1, 1};
    case 1:
      return {0, 1};
    case 2:
      return CGPointZero;
    case 3:
      return {1, 0};
    default:
      return CGPointZero;
  }
}

- (void)_animateToNextPoint
{
  // We can set these on the model here now because later when we animate we set a fromValue
  [_maskGradient setStartPoint:[self _startValueForPhase:_gradientAnimationPhase + 1]];
  [_maskGradient setEndPoint:[self _endValueForPhase:_gradientAnimationPhase + 1]];

  CAMediaTimingFunction *const timingFunction = [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionLinear];
  const NSTimeInterval animationTime = 1.3;

  CABasicAnimation *startPoint = [CABasicAnimation animationWithKeyPath:@"startPoint"];
  startPoint.fromValue = [NSValue valueWithPoint:[self _startValueForPhase:_gradientAnimationPhase]];
  startPoint.toValue = [NSValue valueWithPoint:[self _startValueForPhase:_gradientAnimationPhase + 1]];
  startPoint.delegate = self;
  startPoint.fillMode = kCAFillModeForwards;
  startPoint.timingFunction = timingFunction;
  startPoint.duration = animationTime;
  [_maskGradient addAnimation:startPoint forKey:@"startPointAnimation"];

  CABasicAnimation *endPoint = [CABasicAnimation animationWithKeyPath:@"endPoint"];
  endPoint.fromValue = [NSValue valueWithPoint:[self _endValueForPhase:_gradientAnimationPhase]];
  endPoint.toValue = [NSValue valueWithPoint:[self _endValueForPhase:_gradientAnimationPhase + 1]];
  endPoint.fillMode = kCAFillModeForwards;
  endPoint.timingFunction = timingFunction;
  endPoint.duration = animationTime;
  [_maskGradient addAnimation:endPoint forKey:@"endPointAnimation"];
}

- (void)_stopAnimatingOutlineView
{
  [_maskGradient removeAllAnimations];
  [_borderShape removeAllAnimations];
}

#pragma mark - CAAnimationDelegate

- (void)animationDidStop:(CAAnimation *)anim finished:(BOOL)flag
{
  // Cycle our animation phase
  _gradientAnimationPhase++;
  if (_gradientAnimationPhase >= 4 /* For the 4 corners we animate around */) {
    _gradientAnimationPhase = 0;
  }
  if (self.superview) {
    [self _animateToNextPoint];
  }
}

@end
