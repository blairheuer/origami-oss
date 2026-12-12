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

#import "DECanvasTooltipInfo.h"

#import <Model/DEValue.h>
#import <Utils/NSNumberFormatter+DEAdditions.h>

@implementation DECanvasTooltipInfo

#pragma mark - Public Creation

+ (instancetype)newWithText:(NSString *)text
{
  return [self newWithLines:{
                              {nil, text},
  }];
}

+ (instancetype)newWithPosition:(DEFloatVec2)position
{
  return [self newWithLines:{
                              {@"X", [self floatToString:position.x]},
                              {@"Y", [self floatToString:position.y]},
  }];
}

+ (instancetype)newWithPositionOffset:(DEFloatVec2)position
{
  NSString * (^withSignSuffix)(DEFloat) = ^(DEFloat f) {
    NSString *sign = f >= 0 ? @"+" : @"-";
    return [NSString stringWithFormat:@"%@%@", sign, [self floatToString:fabs(f)]];
  };

  return [self newWithLines:{
                              {@"X", withSignSuffix(position.x)},
                              {@"Y", withSignSuffix(position.y)},
  }];
}

+ (instancetype)newWithSize:(DEValue *)size
{
  diamond::engine::DimensionVec2 dimensionVec2 = size.dimensionVec2Value;

  NSString *width = [self dimensionToString:dimensionVec2.x];
  NSString *height = [self dimensionToString:dimensionVec2.y];
  return [self newWithLines:{
                              {@"W", width},
                              {@"H", height},
  }];
}

+ (instancetype)newWithZRotation:(DEFloat)rotation
{
  return [self newWithText:[NSString stringWithFormat:@"%@\u00b0", [self floatToString:rotation]]];
}

#pragma mark - Creation Helpers

+ (instancetype)newWithLines:(std::vector<DECanvasTooltipInfoLine>)lines
{
  DECanvasTooltipInfo *info = [[self alloc] init];
  if (!info) {
    return nil;
  }

  info->_lines = lines;

  return info;
}

+ (NSString *)floatToString:(DEFloat)floatValue
{
  return [[NSNumberFormatter floatFormatter] stringFromNumber:@(floatValue)];
}

+ (NSString *)dimensionToString:(diamond::engine::Dimension)dimension
{
  NSString *result = @"Grow";
  if (dimension.type == diamond::engine::DimensionType::AUTO) {
    result = @"Auto";
  } else if (dimension.type == diamond::engine::DimensionType::FIXED) {
    result = [self floatToString:dimension.value];
  }
  return result;
}

@end
