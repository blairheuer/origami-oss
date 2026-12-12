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

#import "NSValue+DAdditions.h"

#import <TargetConditionals.h>

#if TARGET_OS_IPHONE
#import <CoreGraphics/CoreGraphics.h>
#endif

@implementation NSValue (DAdditions)

+ (NSValue *)valueWithFloatVec2:(diamond::engine::FloatVec2)vec
{
#if TARGET_OS_IPHONE
  CGPoint p = CGPointMake(vec.x, vec.y);
  return [NSValue valueWithBytes:&p objCType:@encode(CGPoint)];
#else
  return [NSValue valueWithPoint:NSMakePoint(vec.x, vec.y)];
#endif
}

@end
