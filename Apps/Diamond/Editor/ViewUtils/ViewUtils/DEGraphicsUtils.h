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

#pragma once

#import <CoreGraphics/CoreGraphics.h>

#import <Common/DPlatformDefines.h>
#import <Utils/DDefines.h>

static inline DEEdgeInsets DEEdgeInsetsMakeWithSameInset(CGFloat inset)
{
  return (DEEdgeInsets) {inset, inset, inset, inset};
}

static inline CGSize CGPointDifference(CGPoint a, CGPoint b)
{
  return (CGSize) {a.x - b.x, a.y - b.y};
}

static inline CGSize CGSizeAdd(CGSize a, CGSize b)
{
  return (CGSize) {a.width + b.width, a.height + b.height};
}

static inline CGSize CGSizeSubtract(CGSize a, CGSize b)
{
  return (CGSize) {a.width - b.width, a.height - b.height};
}

static inline CGFloat roundToFactor(CGFloat f, CGFloat factor)
{
  f /= factor;
  return floor(f + 0.5) * factor;
}

static inline CGFloat roundToPixelGrid(CGFloat f, CGFloat scale)
{
  return round(f * scale) / scale;
}

static inline CGPoint roundPointToPixelGrid(CGPoint p, CGFloat scale)
{
  return CGPointMake(roundToPixelGrid(p.x, scale), roundToPixelGrid(p.y, scale));
}

static inline CGSize roundSizeToPixelGrid(CGSize s, CGFloat scale)
{
  return CGSizeMake(roundToPixelGrid(s.width, scale), roundToPixelGrid(s.height, scale));
}

static inline CGRect roundRectToPixelGrid(CGRect rect, CGFloat scale)
{
  return (CGRect) {
    roundPointToPixelGrid(rect.origin, scale),
    roundSizeToPixelGrid(rect.size, scale),
  };
}

static inline CGPoint DERectGetMid(CGRect rect)
{
  return CGPointMake(CGRectGetMidX(rect), CGRectGetMidY(rect));
}

static inline CGRect roundRectToPoints(CGRect rect)
{
  // Round position down and size up to always round it outwards.
  return CGRectMake(floor(rect.origin.x), floor(rect.origin.y), ceil(rect.size.width), ceil(rect.size.height));
}

static inline CGPoint roundPoint(CGPoint p)
{
  return CGPointMake(round(p.x), round(p.y));
}

static inline CGSize constrainSizeToSize(CGSize newSize, CGSize constraint)
{
  if (newSize.width > constraint.width && newSize.height > constraint.height) {
    if (newSize.width > newSize.height) {
      // constrain using width
      return {constraint.width, constraint.width * newSize.height / newSize.width};
    } else {
      // constrain using height
      return {constraint.height * newSize.width / newSize.height, constraint.height};
    }
  } else if (newSize.width > constraint.width) {
    return {constraint.width, constraint.width * newSize.height / newSize.width};
  } else if (newSize.height > constraint.height) {
    return {constraint.height * newSize.width / newSize.height, constraint.height};
  }
  return newSize;
}
