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

#import "DEEditorData.h"

#import <Utils/DESafeAccess.h>

NSArray<NSNumber *> *DEJSONArrayFromPoint(CGPoint pt)
{
  return @[ @(pt.x), @(pt.y) ];
}

CGPoint DEPointFromJSONArray(NSArray<NSNumber *> *a)
{
  CGPoint p;
  p.x = a.count > 0 ? [DESafeNumber(a[0]) doubleValue] : 0.0;
  p.y = a.count > 1 ? [DESafeNumber(a[1]) doubleValue] : 0.0;
  return p;
}

NSArray<NSNumber *> *DEJSONArrayFromSize(CGSize sz)
{
  return @[ @(sz.width), @(sz.height) ];
}

CGSize DESizeFromJSONArray(NSArray<NSNumber *> *a)
{
  CGSize sz;
  sz.width = a.count > 0 ? [DESafeNumber(a[0]) doubleValue] : 0.0;
  sz.height = a.count > 1 ? [DESafeNumber(a[1]) doubleValue] : 0.0;
  return sz;
}

NSArray<NSNumber *> *DEJSONArrayFromEdgeInsets(DEdgeInsets insets)
{
  return @[ @(insets.top), @(insets.left), @(insets.bottom), @(insets.right) ];
}

DEdgeInsets DEEdgeInsetsFromJSONArray(NSArray<NSNumber *> *a)
{
  DEdgeInsets insets;
  insets.top = a.count > 0 ? [DESafeNumber(a[0]) doubleValue] : 0.0;
  insets.left = a.count > 1 ? [DESafeNumber(a[1]) doubleValue] : 0.0;
  insets.bottom = a.count > 2 ? [DESafeNumber(a[2]) doubleValue] : 0.0;
  insets.right = a.count > 3 ? [DESafeNumber(a[3]) doubleValue] : 0.0;
  return insets;
}
