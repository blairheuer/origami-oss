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

#import "CGGeometry+DAdditions.h"

#import <algorithm>

#import <diamond/utils/math.h>

CGPoint CGPointScale(const CGPoint &point, const CGFloat scale)
{
  return CGPointMake(point.x * scale, point.y * scale);
}

CGPoint CGPointScale(const CGPoint &point, const CGVector &scale)
{
  return CGPointMake(point.x * scale.dx, point.y * scale.dy);
}

CGSize CGSizeRotate(const CGSize &size)
{
  return CGSizeMake(size.height, size.width);
}

BOOL CGSizeEqualToSizeWithTolerance(const CGSize &size1, const CGSize &size2, const CGFloat tolerance)
{
  return diamond::math::FloatsEqualWithTolerance(size1.width, size2.width, tolerance) &&
    diamond::math::FloatsEqualWithTolerance(size1.height, size2.height, tolerance);
}

BOOL CGPointEqualToPointWithTolerance(const CGPoint &p1, const CGPoint &p2, const CGFloat tolerance)
{
  return diamond::math::FloatsEqualWithTolerance(p1.x, p2.x, tolerance) &&
    diamond::math::FloatsEqualWithTolerance(p1.y, p2.y, tolerance);
}

BOOL CGRectEqualToRectWithTolerance(const CGRect &r1, const CGRect &r2, const CGFloat tolerance)
{
  return CGPointEqualToPointWithTolerance(r1.origin, r2.origin, tolerance) &&
    CGSizeEqualToSizeWithTolerance(r1.size, r2.size, tolerance);
}

CGSize CGSizeScale(const CGSize &size, const CGFloat scale)
{
  return CGSizeMake(size.width * scale, size.height * scale);
}

CGSize CGSizeScale(const CGSize &size, const CGVector &scale)
{
  return CGSizeMake(size.width * scale.dx, size.height * scale.dy);
}

BOOL CATransform3DIsFinite(const CATransform3D &transformToCheck)
{
  return isfinite(transformToCheck.m11) && isfinite(transformToCheck.m12) && isfinite(transformToCheck.m13) &&
    isfinite(transformToCheck.m14) && isfinite(transformToCheck.m21) && isfinite(transformToCheck.m22) &&
    isfinite(transformToCheck.m23) && isfinite(transformToCheck.m24) && isfinite(transformToCheck.m31) &&
    isfinite(transformToCheck.m32) && isfinite(transformToCheck.m33) && isfinite(transformToCheck.m34) &&
    isfinite(transformToCheck.m41) && isfinite(transformToCheck.m42) && isfinite(transformToCheck.m43) &&
    isfinite(transformToCheck.m44);
}

CGPoint CGPointClipToSize(const CGPoint &point, const CGSize &size)
{
  return {.x = std::max(static_cast<CGFloat>(0.0), std::min(point.x, size.width)),
          .y = std::max(static_cast<CGFloat>(0.0), std::min(point.y, size.height))};
}

CGPoint CGPointNormalizedWithSize(const CGPoint &point, const CGSize &size)
{
  CGFloat (^normalize)(const CGFloat value, const CGFloat max) = ^CGFloat(const CGFloat value, const CGFloat max) {
    if (diamond::math::FloatIsZero(max)) {
      return 0.;
    }
    return value / max;
  };

  return {.x = normalize(point.x, size.width), .y = normalize(point.y, size.height)};
}

CGRect CGRectInsetSafely(const CGRect &rect, const CGFloat dx, const CGFloat dy)
{
  CGFloat safeDx = std::min(rect.size.width / 2, dx);
  CGFloat safeDy = std::min(rect.size.height / 2, dy);

  return CGRectInset(rect, safeDx, safeDy);
}

CGFloat CGMagnitude(const CGPoint &vector)
{
  return hypot(vector.x, vector.y);
}

CGPoint CGPointByOffset(const CGPoint &point, const CGPoint &offset)
{
  return CGPointMake(point.x + offset.x, point.y + offset.y);
}

CGPoint CGPointAbsolute(const CGPoint &point)
{
  return CGPointMake(std::fabs(point.x), std::fabs(point.y));
}

BOOL CGFloatHasNaNs(const CGFloat v)
{
  return std::isnan(v) || std::isinf(v);
}

CGFloat CGFloatKillNaNs(const CGFloat v)
{
  return CGFloatHasNaNs(v) ? 0. : v;
}

BOOL CGSizeHasNaNs(const CGSize &v)
{
  return CGFloatHasNaNs(v.width) || CGFloatHasNaNs(v.height);
}

CGSize CGSizeKillNaNs(const CGSize &v)
{
  return {CGFloatKillNaNs(v.width), CGFloatKillNaNs(v.height)};
}

BOOL CGPointHasNaNs(const CGPoint &v)
{
  return CGFloatHasNaNs(v.x) || CGFloatHasNaNs(v.y);
}

CGPoint CGPointKillNaNs(const CGPoint &v)
{
  return {CGFloatKillNaNs(v.x), CGFloatKillNaNs(v.y)};
}

BOOL CGRectHasNaNs(const CGRect &v)
{
  return CGPointHasNaNs(v.origin) || CGSizeHasNaNs(v.size);
}

CGRect CGRectKillNaNs(const CGRect &v)
{
  return {CGPointKillNaNs(v.origin), CGSizeKillNaNs(v.size)};
}

#ifdef __cplusplus

CGPoint operator+(const CGPoint &p1, const CGPoint &p2)
{
  return {p1.x + p2.x, p1.y + p2.y};
}

CGPoint operator-(const CGPoint &p1, const CGPoint &p2)
{
  return {p1.x - p2.x, p1.y - p2.y};
}

CGFloat CGPointMagnitude(const CGPoint &point)
{
  return sqrt(point.x * point.x + point.y * point.y);
}

CGFloat CGPointDistance(const CGPoint &a, const CGPoint &b)
{
  return CGPointMagnitude(a - b);
}

CGPoint CGPointRotate(const CGPoint &point, const CGPoint &center, const CGFloat radians)
{
  CGPoint a = point;
  CGFloat sine = sin(radians);
  CGFloat cosine = cos(radians);

  // Offset by our center point
  a.x -= center.x;
  a.y -= center.y;

  // rotate point
  CGPoint rotated = CGPointMake(a.x * cosine - a.y * sine, a.x * sine + a.y * cosine);

  // Offset back
  a.x = rotated.x + center.x;
  a.y = rotated.y + center.y;
  return a;
}

#endif
