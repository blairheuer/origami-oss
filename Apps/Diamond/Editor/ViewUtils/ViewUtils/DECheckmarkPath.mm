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

#import "DECheckmarkPath.h"

static CGPathRef deCheckmarkPath(CGFloat scale)
{
  // I exported this via PaintCode, then changed it to a CGPath with some regexes
  CGMutablePathRef path;
  CGAffineTransform moe = CGAffineTransformMakeScale(scale, scale);
  moe = CGAffineTransformTranslate(moe, -7, -6);
  CGAffineTransform *m = &moe;
  path = CGPathCreateMutable();
  CGPathMoveToPoint(path, m, 22.87, 12.59);
  CGPathAddLineToPoint(path, m, 22.87, 12.59);
  CGPathAddLineToPoint(path, m, 17.46, 21.53);
  CGPathAddLineToPoint(path, m, 17.46, 21.53);
  CGPathAddCurveToPoint(path, m, 17.29, 21.76, 17.04, 21.92, 16.73, 21.98);
  CGPathAddCurveToPoint(path, m, 16.43, 22.04, 16.13, 21.97, 15.9, 21.83);
  CGPathAddLineToPoint(path, m, 15.9, 21.83);
  CGPathAddCurveToPoint(path, m, 15.9, 21.83, 15.25, 20.93, 15.49, 20.55);
  CGPathAddCurveToPoint(path, m, 16.05, 19.64, 16.28, 19.5, 16.28, 19.5);
  CGPathAddLineToPoint(path, m, 21.04, 11.44);
  CGPathAddLineToPoint(path, m, 21.04, 11.44);
  CGPathAddCurveToPoint(path, m, 21.21, 11.21, 21.46, 11.05, 21.77, 10.99);
  CGPathAddCurveToPoint(path, m, 22.38, 10.87, 22.96, 11.24, 23.06, 11.81);
  CGPathAddCurveToPoint(path, m, 23.11, 12.09, 23.04, 12.37, 22.87, 12.59);
  CGPathCloseSubpath(path);
  CGPathMoveToPoint(path, m, 17.27, 21.66);
  CGPathAddLineToPoint(path, m, 17.27, 21.66);
  CGPathAddCurveToPoint(path, m, 17.06, 21.85, 16.78, 21.97, 16.47, 21.97);
  CGPathAddCurveToPoint(path, m, 16.16, 21.97, 15.88, 21.85, 15.68, 21.66);
  CGPathAddLineToPoint(path, m, 15.68, 21.66);
  CGPathAddLineToPoint(path, m, 12.73, 19.06);
  CGPathAddLineToPoint(path, m, 12.73, 19.06);
  CGPathAddCurveToPoint(path, m, 12.53, 18.87, 12.4, 18.61, 12.4, 18.32);
  CGPathAddCurveToPoint(path, m, 12.4, 17.74, 12.91, 17.28, 13.53, 17.28);
  CGPathAddCurveToPoint(path, m, 13.84, 17.28, 14.12, 17.39, 14.32, 17.58);
  CGPathAddLineToPoint(path, m, 14.32, 17.58);
  CGPathAddLineToPoint(path, m, 17.3, 20.06);
  CGPathAddLineToPoint(path, m, 17.27, 21.66);
  CGPathCloseSubpath(path);
  return path;
}

CGPathRef deCheckmarkPathLarge(void) CF_RETURNS_NOT_RETAINED
{
  static CGPathRef path;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    path = deCheckmarkPath(0.75);
  });
  return path;
}

CGPathRef deCheckmarkPathSmall(void) CF_RETURNS_NOT_RETAINED
{
  static CGPathRef path;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    path = deCheckmarkPath(0.5);
  });
  return path;
}
