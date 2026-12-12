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

#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

/**
 @abstract Creates a simple curved bezier path through the bounding box eclosed by the points from (top right) and to (bottom left).
 @param from The start of the bezier path;
 @param to The end of the beizer path;
 @param shouldLocalizeStartingPoint Whether or not to make the starting point of this path {0, halfHeight}.
 */
D_EXTERN CGPathRef DECreateCurvedBezierBetweenPoints(CGPoint from, CGPoint to, BOOL shouldLocalizeStartingPoint);

/**
 @abstract Creates a catenary curve through the bounding box eclosed by the points from (top right) and to (bottom left).
 @param from The start of the path;
 @param to The end of the path;
 @param lengthFactor How long the "rope" should be as a factor of distance between points, >1 is a normal catenary whereas <1 forms a catenary arch;
 @param shouldLocalizeStartingPoint Whether or not to make the starting point of this path {0, halfHeight}.
 */
D_EXTERN CGPathRef DECreateCatenaryBetweenPoints(CGPoint from,
                                                 CGPoint to,
                                                 CGFloat lengthFactor,
                                                 BOOL shouldLocalizeStartingPoint);

extern const CGFloat kCatenaryMinimumLengthFactor;

NS_ASSUME_NONNULL_END
