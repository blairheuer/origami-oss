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

#import "DEGradientColor+JSON.h"

#import <Common/DEGradientStop.h>
#import <Common/DEGradientStop+JSON.h>
#import <Utils/DESafeAccess.h>

NS_ASSUME_NONNULL_BEGIN

static NSString *const kTypeKey = @"type";
static NSString *const kStopsKey = @"stops";
static NSString *const kStartPointKey = @"startPoint";
static NSString *const kEndPointKey = @"endPoint";
static NSString *const kRatioKey = @"ratio";

static CGFloat const kDefaultRatio = 1.0;

static CGFloat const kDefaultStartPositionX = 0.0;
static CGFloat const kDefaultStartPositionY = 0.0;
static CGFloat const kDefaultEndPositionX = 1.0;
static CGFloat const kDefaultEndPositionY = 1.0;

@implementation DEGradientColor (JSON)

+ (DEGradientColor *)fromDictionaryRepresentation:(NSDictionary<NSString *, id> *)json
{
  NSString *type = DESafeString(json[kTypeKey]) ?: @"linear";

  NSMutableArray<DEGradientStop *> *stops = [NSMutableArray array];
  NSArray *stopsArray = DESafeArray(json[kStopsKey]);
  for (id stopObj in stopsArray) {
    NSDictionary *stopDict = DESafeDictionary(stopObj);
    if (stopDict) {
      [stops addObject:[DEGradientStop fromDictionaryRepresentation:stopDict]];
    }
  }

  CGFloat startPositionX = kDefaultStartPositionX;
  CGFloat startPositionY = kDefaultStartPositionY;
  NSDictionary *startPointDict = DESafeDictionary(json[kStartPointKey]);
  if (startPointDict) {
    startPositionX = [DESafeNumber(startPointDict[@"x"]) doubleValue];
    startPositionY = [DESafeNumber(startPointDict[@"y"]) doubleValue];
  }

  CGFloat endPositionX = kDefaultEndPositionX;
  CGFloat endPositionY = kDefaultEndPositionY;
  NSDictionary *endPointDict = DESafeDictionary(json[kEndPointKey]);
  if (endPointDict) {
    endPositionX = [DESafeNumber(endPointDict[@"x"]) doubleValue];
    endPositionY = [DESafeNumber(endPointDict[@"y"]) doubleValue];
  }

  CGFloat ratio = kDefaultRatio;
  NSNumber *ratioNumber = DESafeNumber(json[kRatioKey]);
  if (ratioNumber != nil) {
    ratio = [ratioNumber doubleValue];
  }

  return [[DEGradientColor alloc] initWithType:type
                                         stops:stops
                                startPositionX:startPositionX
                                startPositionY:startPositionY
                                  endPositionX:endPositionX
                                  endPositionY:endPositionY
                                         ratio:ratio];
}

- (NSDictionary<NSString *, id> *)dictionaryRepresentation
{
  NSMutableArray<NSDictionary *> *stopsArray = [NSMutableArray arrayWithCapacity:self.stops.count];
  for (DEGradientStop *stop in self.stops) {
    [stopsArray addObject:[stop dictionaryRepresentation]];
  }

  return @{
    kTypeKey : self.type ?: @"linear",
    kStopsKey : stopsArray,
    kStartPointKey : @ {@"x" : @(self.startPositionX), @"y" : @(self.startPositionY)},
    kEndPointKey : @ {@"x" : @(self.endPositionX), @"y" : @(self.endPositionY)},
    kRatioKey : @(self.ratio),
  };
}

- (diamond::engine::GradientColor)toEngineGradientColor
{
  using namespace diamond::engine;

  std::vector<GradientStop> engineStops;
  engineStops.reserve(self.stops.count);

  for (DEGradientStop *stop in self.stops) {
    GradientStop engineStop;
    engineStop.position = stop.position;
    engineStop.color = {static_cast<float>(stop.red),
                        static_cast<float>(stop.green),
                        static_cast<float>(stop.blue),
                        static_cast<float>(stop.alpha)};
    engineStops.push_back(engineStop);
  }

  GradientColorType engineType = GradientColorType::LINEAR;
  if ([self.type isEqualToString:@"radial"]) {
    engineType = GradientColorType::RADIAL;
  } else if ([self.type isEqualToString:@"none"]) {
    engineType = GradientColorType::NONE;
  }

  diamond::engine::Point startPos = {static_cast<float>(self.startPositionX), static_cast<float>(self.startPositionY)};
  diamond::engine::Point endPos = {static_cast<float>(self.endPositionX), static_cast<float>(self.endPositionY)};

  Float ratio = static_cast<float>(self.ratio);

  return GradientColor(engineStops, engineType, startPos, endPos, ratio);
}

@end

NS_ASSUME_NONNULL_END
