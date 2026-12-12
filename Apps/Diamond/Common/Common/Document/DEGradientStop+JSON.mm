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

#import "DEGradientStop+JSON.h"

#import <Utils/DESafeAccess.h>
#import <diamond/foundation/color_utils.h>

NS_ASSUME_NONNULL_BEGIN

static NSString *const kProgressKey = @"progress";
static NSString *const kColorKey = @"color";

@implementation DEGradientStop (JSON)

+ (DEGradientStop *)fromDictionaryRepresentation:(NSDictionary<NSString *, id> *)json
{
  CGFloat position = [DESafeNumber(json[kProgressKey]) doubleValue];

  CGFloat red = 0.0;
  CGFloat green = 0.0;
  CGFloat blue = 0.0;
  CGFloat alpha = 1.0;

  NSString *hexColor = DESafeString(json[kColorKey]);
  if (hexColor) {
    diamond::engine::rgba color = diamond::engine::HEXTORGBA(hexColor.UTF8String);
    red = color.r;
    green = color.g;
    blue = color.b;
    alpha = color.a;
  }

  return [[DEGradientStop alloc] initWithPosition:position red:red green:green blue:blue alpha:alpha];
}

- (NSDictionary<NSString *, id> *)dictionaryRepresentation
{
  diamond::engine::rgba color = {static_cast<float>(self.red),
                                 static_cast<float>(self.green),
                                 static_cast<float>(self.blue),
                                 static_cast<float>(self.alpha)};
  std::string hexString = diamond::engine::RGBATOHEX(color);
  return @{
    kProgressKey : @(self.position),
    kColorKey : [@"#" stringByAppendingString:@(hexString.c_str())],
  };
}

@end

NS_ASSUME_NONNULL_END
