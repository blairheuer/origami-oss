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

#import "DEConnectionView.h"

#import <iostream>
#import <numeric>

#import <DesktopUIUtils/NSBezierPath+DEAdditions.h>
#import <DiamondPreferences/DEPreferences.h>
#import <Utils/DSetterDefines.h>
#import <pop/POP.h>

static NSString *const kControlPointsAnimation = @"kControlPointsAnimation";

// "Ropes" of length 110% the distance between point 1 and 2 seem to be visually appealing
// Of course, a rope of 100% length the distance between two points is "taut" and thus a
// straight line, and furthermore the length factor cannot be under 100% because a rope
// cannot be less than the distance between the two points.
const CGFloat kDECatenaryLengthFactor = 1.1;
const CGFloat kDELineSpacing = 5.f;
const CGFloat kDELineSegmentLength = 10.f;

@implementation DEConnectionView {
  POPSpringAnimation *_controlPointAnimation;

  std::vector<CGPoint> _animatedControlPoints;
  CGFloat _animatedCatenaryAbsoluteLength;

  CAShapeLayer *_lineLayer;
}

- (instancetype)init
{
  return [super initWithFrame:CGRectZero];
}

- (void)dealloc
{
  [self pop_removeAnimationForKey:kControlPointsAnimation];
}

- (BOOL)wantsDefaultClipping
{
  return NO;
}

+ (CGRect)frameForConnectionWithPoints:(const std::vector<CGPoint> &)points lineWidth:(CGFloat)lineWidth
{
  CGRect boundingBox = CGRectNull;
  for (const auto &point : points) {
    CGRect frameForPoint = {point, {1, 1}};
    if (CGRectIsNull(boundingBox)) {
      boundingBox = frameForPoint;
    } else {
      boundingBox = CGRectUnion(boundingBox, frameForPoint);
    }
  }
  // Make sure we account for line thickness
  return CGRectInset(boundingBox, -lineWidth, -lineWidth);
}

static inline bool operator==(const CGPoint &left, const CGPoint &right)
{
  return CGPointEqualToPoint(left, right);
}

- (BOOL)canDrawSubviewsIntoLayer
{
  return YES;
}

- (void)setPoints:(std::vector<CGPoint>)points
{
  DSetterReturnIfSameValue(_points, points);

  _points = points;

  if (_connectionStyle == DEConnectionStyleAnimated) {
    [self _setPointsAnimated:points];
  } else if (_connectionStyle == DEConnectionStyleCatenary) {
    [self _setPointsAnimatedCatenary:points lengthFactor:kDECatenaryLengthFactor];
  } else {
    [self pop_removeAnimationForKey:kControlPointsAnimation];
  }

  [self setNeedsDisplay:YES];
}

- (CGPoint)localPoint:(CGPoint)point
{
  const CGRect frame = self.frame;
  return {point.x - frame.origin.x, point.y - frame.origin.y};
}

- (void)layout
{
  [super layout];

  _lineLayer.frame = self.bounds;
  _lineLayer.lineDashPattern = @[ @(kDELineSegmentLength), @(kDELineSpacing) ];
  [self _animateMarchingAntsIfNeeded];

  // Make sure we have the *minimum* number of points needed to draw this connection
  if (_points.size() < 2) {
    return;
  }

  // Straight lines can have more than 2 points, so special case them here
  if (_connectionStyle == DEConnectionStyleStraight) {
    // Straight line, previousPoint -> currentPoint
    CGMutablePathRef linePath = CGPathCreateMutable();

    int idx = 0;
    for (const CGPoint &point : _points) {
      CGPoint local = [self localPoint:point];
      if (idx == 0) {
        // First point so move
        CGPathMoveToPoint(linePath, NULL, local.x, local.y);
      } else {
        // Draw to this point
        CGPathAddLineToPoint(linePath, NULL, local.x, local.y);
      }
      ++idx;
    }

    _lineLayer.path = linePath;

    CGPathRelease(linePath);

    // Return early to be safe
    return;
  }

  // Handle other line types - which only support 2 points for now
  const CGPoint previousPoint = [self localPoint:_points[0]];
  const CGPoint currentPoint = [self localPoint:_points[1]];

  if (_connectionStyle == DEConnectionStyleCurved) {
    // Curved line, previousPoint -> currentPoint
    CGPathRef linePath = DECreateCurvedBezierBetweenPoints(previousPoint, currentPoint, NO);

    _lineLayer.path = linePath;

    CGPathRelease(linePath);
  } else if (_connectionStyle == DEConnectionStyleAnimated) {
    if (_animatedControlPoints.size() < 2) {
      return;
    }

    // Animated curved line, previousPoint -> currentPoint
    CGMutablePathRef linePath = CGPathCreateMutable();

    CGPathMoveToPoint(linePath, NULL, previousPoint.x, previousPoint.y);

    const CGPoint cp1 = [self localPoint:_animatedControlPoints[0]];
    const CGPoint cp2 = [self localPoint:_animatedControlPoints[1]];

    CGPathAddCurveToPoint(linePath, NULL, cp1.x, cp1.y, cp2.x, cp2.y, currentPoint.x, currentPoint.y);

    _lineLayer.path = linePath;

    CGPathRelease(linePath);
  } else if (_connectionStyle == DEConnectionStyleCatenary) {
    // The POP Spring animation operates on absolute distances, but prior to feeding this back into the catenary creator,
    // we have to convert it back into a length factor, as our catenary code works based off of relative length factors
    // not absolute lengths. Luckily, the derived length factor also maintains sagging versus arching implicitly based on
    // a midpoint of 1. Although catenary wires always sag at rest, they arch based on oscillations of the spring.
    const CGFloat distance =
      sqrt(pow(currentPoint.x - previousPoint.x, 2.0) + pow(currentPoint.y - previousPoint.y, 2.0));
    const CGFloat adjustedLengthFactor = _animatedCatenaryAbsoluteLength / distance;
    CGPathRef linePath = DECreateCatenaryBetweenPoints(previousPoint, currentPoint, adjustedLengthFactor, NO);

    _lineLayer.path = linePath;

    CGPathRelease(linePath);
  }
}

- (NSView *)hitTest:(NSPoint)aPoint
{
  return nil;
}

- (BOOL)isFlipped
{
  return YES;
}

#pragma mark - Animations

- (void)_animateMarchingAntsIfNeeded
{
  if ([_lineLayer animationForKey:@"marchAnimation"] == nil) {
    // Add the animation after re-calculating the dash properties
    CABasicAnimation *march = [CABasicAnimation animationWithKeyPath:@"lineDashPhase"];
    march.fromValue = @(kDELineSegmentLength + kDELineSpacing);
    march.duration = 1.2;
    march.repeatCount = CGFLOAT_MAX;
    [_lineLayer addAnimation:march forKey:@"marchAnimation"];
  }
}

- (void)_setPointsAnimated:(std::vector<CGPoint> &)points
{
  CGPoint previousPoint = points[0];
  CGPoint currentPoint = points[1];

  const CGFloat midpointX = (previousPoint.x + currentPoint.x) / 2.0;
  CGPoint cp1 = {midpointX, previousPoint.y};
  CGPoint cp2 = {midpointX, currentPoint.y};

  if ((_controlPointAnimation == nil) && !CGPointEqualToPoint(points[0], points[1])) {
    self.wantsLayer = YES;
    self.layer.masksToBounds = NO;

    _animatedControlPoints = {cp1, cp2};

    _controlPointAnimation = [POPSpringAnimation
      animationWithCustomPropertyReadBlock:^(DEConnectionView *connectionView, CGFloat *values) {
        values[0] = connectionView->_animatedControlPoints[0].x;
        values[1] = connectionView->_animatedControlPoints[0].y;
        values[2] = connectionView->_animatedControlPoints[1].x;
        values[3] = connectionView->_animatedControlPoints[1].y;
      }
      writeBlock:^(DEConnectionView *connectionView, const CGFloat *values) {
        connectionView->_animatedControlPoints[0].x = values[0];
        connectionView->_animatedControlPoints[0].y = values[1];
        connectionView->_animatedControlPoints[1].x = values[2];
        connectionView->_animatedControlPoints[1].y = values[3];

        [connectionView setNeedsLayout:YES];
        [connectionView setNeedsDisplay:YES];
      }];
    _controlPointAnimation.springSpeed = 7.0;
    _controlPointAnimation.springBounciness = 15.0;
    _controlPointAnimation.removedOnCompletion = NO;
    [self pop_addAnimation:_controlPointAnimation forKey:kControlPointsAnimation];
  }

  _controlPointAnimation.toValue = [NSValue valueWithCGRect:CGRectMake(cp1.x, cp1.y, cp2.x, cp2.y)];
}

- (void)_setPointsAnimatedCatenary:(std::vector<CGPoint> &)points lengthFactor:(CGFloat)lengthFactor
{
  CGPoint previousPoint = points[0];
  CGPoint currentPoint = points[1];

  const CGFloat distance =
    sqrt(pow(currentPoint.x - previousPoint.x, 2.0) + pow(currentPoint.y - previousPoint.y, 2.0));
  const CGFloat length = distance * std::max(kCatenaryMinimumLengthFactor, lengthFactor);

  if ((_controlPointAnimation == nil) && !CGPointEqualToPoint(points[0], points[1])) {
    self.wantsLayer = YES;
    self.layer.masksToBounds = NO;

    _animatedCatenaryAbsoluteLength = length;

    _controlPointAnimation = [POPSpringAnimation
      animationWithCustomPropertyReadBlock:^(DEConnectionView *connectionView, CGFloat *values) {
        values[0] = connectionView->_animatedCatenaryAbsoluteLength;
      }
      writeBlock:^(DEConnectionView *connectionView, const CGFloat *values) {
        connectionView->_animatedCatenaryAbsoluteLength = values[0];

        [connectionView setNeedsLayout:YES];
        [connectionView setNeedsDisplay:YES];
      }];
    _controlPointAnimation.springSpeed = 0.0;
    _controlPointAnimation.springBounciness = 0.0;
    _controlPointAnimation.removedOnCompletion = NO;
    [self pop_addAnimation:_controlPointAnimation forKey:kControlPointsAnimation];
  }

  _controlPointAnimation.toValue = @(length);
}

#pragma mark - Getters / Setters

- (CAShapeLayer *)lineLayer
{
  if (_lineLayer == nil) {
    _lineLayer = [CAShapeLayer layer];
    _lineLayer.fillColor = nil;
    _lineLayer.opacity = 1.0;
    _lineLayer.lineCap = kCALineCapRound;
    [self.layer addSublayer:_lineLayer];
  }

  return _lineLayer;
}

- (void)setLineWidth:(CGFloat)lineWidth
{
  [CATransaction begin];
  [CATransaction setDisableActions:YES];

  self.lineLayer.lineWidth = lineWidth;

  [CATransaction commit];
}

- (CGFloat)lineWidth
{
  return self.lineLayer.lineWidth;
}

- (void)setLineColor:(NSColor *)lineColor
{
  self.lineLayer.strokeColor = lineColor.CGColor;
}

- (NSColor *)lineColor
{
  return [NSColor colorWithCGColor:self.lineLayer.strokeColor];
}

@end
