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

#import "NSBezierPath+DEAdditions.h"

#include <algorithm>

NS_ASSUME_NONNULL_BEGIN

const CGFloat catenarySmallXDistance = 75;
const CGFloat catenarySmallXDistanceInterval = 0.9;
const CGFloat catenaryMaximumLineSegments = 150;
const CGFloat kCatenaryMinimumLengthFactor = 1.00001;

struct DECatenaryPreprocessInfo {
  CGFloat a = 0;
  CGFloat p = 0;
  CGFloat q = 0;
};

static CGFloat coth(CGFloat x)
{
  return 1.0 / tanh(x);
}

static CGFloat catenary(DECatenaryPreprocessInfo catenaryPreprocessInfo, CGFloat x)
{
  return catenaryPreprocessInfo.a * cosh((x - catenaryPreprocessInfo.p) / catenaryPreprocessInfo.a) +
    catenaryPreprocessInfo.q;
}

static CGFloat catenaryDeriveA(CGFloat l, CGFloat h, CGFloat v)
{
  const CGFloat step = 1.0;
  const CGFloat precision = 0.0001;

  CGFloat a = 0.0;
  do {
    a += step;
  } while (sqrt(pow(l, 2.0) - pow(v, 2.0)) < 2.0 * a * sinh(h / (2.0 * a)));

  CGFloat aPrev = a - step;
  CGFloat aNext = a;
  do {
    a = (aPrev + aNext) / 2.0;
    if (sqrt(pow(l, 2.0) - pow(v, 2.0)) < 2.0 * a * sinh(h / (2.0 * a))) {
      aPrev = a;
    } else {
      aNext = a;
    }
  } while (aNext - aPrev > precision);

  return -a;
}

static DECatenaryPreprocessInfo catenaryPreprocess(CGFloat lengthFactor, CGPoint p1, CGPoint p2)
{
  const CGFloat h = p2.x - p1.x;
  const CGFloat v = p2.y - p1.y;

  CGFloat adjustedLengthFactor = lengthFactor;
  CGFloat aMultiplier = 1;
  // If the length factor is less than 1, the length factor is flipped to be greater
  // than 1 at the same distance from 1 (e.g. 0.9 -> 1.1, 0.1 distance). Also, the
  // a value is negated. This leads to a catenary arch. In other words, 1 is the midpoint
  // between normal sagging catenary (>1) and catenary arch (<1) and the distance from 1
  // defines the value of this parameter.
  if (lengthFactor < 1) {
    adjustedLengthFactor = 1 + (1 - lengthFactor);
    aMultiplier = -1;
  }
  const CGFloat distance = sqrt(pow(h, 2.0) + pow(v, 2.0));
  const CGFloat l = distance * std::max(kCatenaryMinimumLengthFactor, adjustedLengthFactor);

  const CGFloat a = aMultiplier * catenaryDeriveA(l, h, v);

  const CGFloat p = (p1.x + p2.x - a * log((l + v) / (l - v))) / 2.0;
  const CGFloat q = (p1.y + p2.y - l * coth(h / (2.0 * a))) / 2.0;

  return DECatenaryPreprocessInfo {
    .a = a,
    .p = p,
    .q = q,
  };
}

CGPathRef DECreateCurvedBezierBetweenPoints(CGPoint from, CGPoint to, BOOL shouldLocalizeStartingPoint)
{
  CGMutablePathRef path = CGPathCreateMutable();

  if (shouldLocalizeStartingPoint) {
    const CGFloat width = (to.x - from.x);
    const CGFloat halfWidth = (width / 2.0);
    const CGFloat height = (to.y - from.y);
    const CGFloat halfHeight = (height / 2.0);

    CGPathMoveToPoint(path, NULL, 0.0, -halfHeight);
    CGPathAddCurveToPoint(path, NULL, halfWidth, -halfHeight, halfWidth, halfHeight, width, halfHeight);
  } else {
    const CGFloat midpointX = (from.x + to.x) / 2.0;
    CGPoint cp1 = {midpointX, from.y};
    CGPoint cp2 = {midpointX, to.y};

    CGPathMoveToPoint(path, NULL, from.x, from.y);
    CGPathAddCurveToPoint(path, NULL, cp1.x, cp1.y, cp2.x, cp2.y, to.x, to.y);
  }

  return path;
}

// Wikipedia says: "a catenary is the curve that an idealized hanging chain or cable assumes under its
// own weight when supported only at its ends in a uniform gravitational field"
// Thanks to the following blog posts for breaking down the math:
// https://www.alanzucconi.com/2020/12/13/catenary-1/
// https://www.alanzucconi.com/2020/12/13/catenary-2/
CGPathRef
DECreateCatenaryBetweenPoints(CGPoint from, CGPoint to, CGFloat lengthFactor, BOOL shouldLocalizeStartingPoint)
{
  CGMutablePathRef path = CGPathCreateMutable();

  CGFloat fromX = from.x;
  CGFloat fromY = from.y;
  CGFloat toX = to.x;
  CGFloat toY = to.y;

  if (shouldLocalizeStartingPoint) {
    const CGFloat width = (to.x - from.x);
    const CGFloat height = (to.y - from.y);
    const CGFloat halfHeight = (height / 2.0);
    fromX = 0.0;
    fromY = -halfHeight;
    toX = width;
    toY = halfHeight;
  }

  // "From" point must always be to the left of the "to" point
  if (fromX > toX) {
    const CGFloat fromX_ = fromX;
    const CGFloat fromY_ = fromY;
    fromX = toX;
    fromY = toY;
    toX = fromX_;
    toY = fromY_;
  }

  // If from and to are on the same x, then instead of a catenary, we draw a "hanging" vertical line
  if (fromX == toX) {
    const CGFloat x = fromX;
    const CGFloat firstY = fromY < toY ? fromY : toY;
    const CGFloat lastY = fromY < toY ? toY : fromY;
    CGPathMoveToPoint(path, NULL, x, firstY);
    CGPathAddLineToPoint(path, NULL, x, lastY * std::max(kCatenaryMinimumLengthFactor, lengthFactor));
    return path;
  }

  const CGFloat xDistance = toX - fromX;
  // This seems to work well to cut down the number of line segments needed while maintaining visual fidelity
  // Narrower curves (smaller x distance) have sharper turns and need higher sampling whereas wider curves
  // can be sampled at a much smaller rate. For example, if x1 and x2 have 400 distance, an interval of ~8.6
  // will suffice (versus the default "safe" interval of 1). On the otherhand, if x1 and x2 have only 50 distance
  // we use an interval of 0.9 instead of 1. This means ~55 line segments for 50 distance and ~47 line segments
  // for 400 distance. In absolute terms, for reasonable numbers (1 to 3 digit x distances), the number of line
  // segments is fairly grounded and remains in the 10s.
  const CGFloat niceInterval = xDistance > catenarySmallXDistance ? log2(xDistance) : catenarySmallXDistanceInterval;
  // For really long x distances, we sacrifice fidelity and cap the interval to yield 150 line segments max.
  const CGFloat interval =
    xDistance / niceInterval <= catenaryMaximumLineSegments ? niceInterval : xDistance / catenaryMaximumLineSegments;

  const DECatenaryPreprocessInfo catenaryPreprocessInfo =
    catenaryPreprocess(lengthFactor, CGPointMake(fromX, fromY), CGPointMake(toX, toY));

  const CGFloat firstX = fromX;
  const CGFloat firstY = catenary(catenaryPreprocessInfo, firstX);
  CGPathMoveToPoint(path, NULL, firstX, firstY);

  for (CGFloat x = firstX + interval; x < toX; x += interval) {
    CGFloat y = catenary(catenaryPreprocessInfo, x);
    CGPathAddLineToPoint(path, NULL, x, y);
  }

  const CGFloat lastX = toX;
  const CGFloat lastY = catenary(catenaryPreprocessInfo, lastX);
  CGPathAddLineToPoint(path, NULL, lastX, lastY);

  return path;
}

NS_ASSUME_NONNULL_END
