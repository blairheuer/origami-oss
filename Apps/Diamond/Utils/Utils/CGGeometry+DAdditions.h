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

#import <Foundation/Foundation.h>
#import <QuartzCore/QuartzCore.h>

/// @return Returns the point scaled by the scale factor.
CGPoint CGPointScale(const CGPoint &point, const CGFloat scale);

/// @return Returns the point scaled by the scale factor vector.
CGPoint CGPointScale(const CGPoint &point, const CGVector &scale);

/// @return Returns a new size with width and height rotated.
CGSize CGSizeRotate(const CGSize &size);

/// @return Returns whether the sizes are equal, using tolerance.
BOOL CGSizeEqualToSizeWithTolerance(const CGSize &size1, const CGSize &size2, const CGFloat tolerance);

/// @return Returns whether the points are equal, using tolerance.
BOOL CGPointEqualToPointWithTolerance(const CGPoint &p1, const CGPoint &p2, const CGFloat tolerance);

/// @return Returns whether the rectangles are equal, using tolerance.
BOOL CGRectEqualToRectWithTolerance(const CGRect &r1, const CGRect &r2, const CGFloat tolerance);

/// @return Returns the size scaled by the scale factor.
CGSize CGSizeScale(const CGSize &size, const CGFloat scale);

/// @return Returns the size scaled by the scale factor vector.
CGSize CGSizeScale(const CGSize &size, const CGVector &scale);

/// @return Returns YES if every element of the transform is finite (is not nan or inf).
BOOL CATransform3DIsFinite(const CATransform3D &transformToCheck);

/// @return Returns a point that is never negative nor bigger than size.
CGPoint CGPointClipToSize(const CGPoint &point, const CGSize &size);

/// @return Returns always a point that is between [0-1] with base on the size.
CGPoint CGPointNormalizedWithSize(const CGPoint &point, const CGSize &size);

/// CGRectInset will create a rect with origin +inf,+inf if the size of the rect goes
/// below 0. This method adds some checks to make sure that doesn't happen.
CGRect CGRectInsetSafely(const CGRect &rect, const CGFloat dx, const CGFloat dy);

/// @return Returns the magnitude of a point.
CGFloat CGMagnitude(const CGPoint &vector);

/// Essentially it adds a point into another point.
/// @return Returns a new point with the offset point added.
CGPoint CGPointByOffset(const CGPoint &point, const CGPoint &offset);

/// @return Returns a new point with the abolute X and Y components.
CGPoint CGPointAbsolute(const CGPoint &point);

/// @return Returns whether the value is not a number or infinite.
BOOL CGFloatHasNaNs(const CGFloat v);

/// @return Returns 0 if the value is not a number or infinite.
CGFloat CGFloatKillNaNs(const CGFloat v);

/// @return Returns whether the size has not a number or infinite.
BOOL CGSizeHasNaNs(const CGSize &v);

/// @returns Returns 0 for either size component when such component is not a number or infinite.
CGSize CGSizeKillNaNs(const CGSize &v);

/// @return Returns whether the point has not a number or infinite.
BOOL CGPointHasNaNs(const CGPoint &v);

/// @returns Returns 0 for either point component when such component is not a number or infinite.
CGPoint CGPointKillNaNs(const CGPoint &v);

/// @return Returns whether the rect has not a number or infinite.
BOOL CGRectHasNaNs(const CGRect &v);

/// @returns Returns 0 for any component that is not a number or infinite.
CGRect CGRectKillNaNs(const CGRect &v);

#ifdef __cplusplus

/// @returns Returns the sum of the two points.
CGPoint operator+(const CGPoint &p1, const CGPoint &p2);

/// @returns Returns the difference of the two points.
CGPoint operator-(const CGPoint &p1, const CGPoint &p2);

/// @returns Returns the magniture of a point.
CGFloat CGPointMagnitude(const CGPoint &point);

/// @returns Returns the distance between two points.
CGFloat CGPointDistance(const CGPoint &a, const CGPoint &b);

/// @returns Returns a point rotated by an angle in radians and an anchor point as center.
CGPoint CGPointRotate(const CGPoint &a, const CGPoint &center, const CGFloat radians);

#endif
