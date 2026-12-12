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

#import "DDocumentColors+JSON.h"

#import <Common/DEGradientColor+JSON.h>
#import <Utils/DESafeAccess.h>

NS_ASSUME_NONNULL_BEGIN

static NSString *const kSolidColorsKey = @"solidColors";
static NSString *const kGradientColorsKey = @"gradientColors";
static NSString *const kFileVersionKey = @"fileVersion";

static NSInteger const kCurrentFileVersion = 1;

@implementation DDocumentColors (JSON)

+ (DDocumentColors *)fromDictionaryRepresentation:(NSDictionary<NSString *, id> *)json
{
  NSMutableArray<DEGradientColor *> *solidColors = [NSMutableArray array];
  NSArray *solidColorsArray = DESafeArray(json[kSolidColorsKey]);
  for (id colorObj in solidColorsArray) {
    NSDictionary *colorDict = DESafeDictionary(colorObj);
    if (colorDict) {
      [solidColors addObject:[DEGradientColor fromDictionaryRepresentation:colorDict]];
    }
  }

  NSMutableArray<DEGradientColor *> *gradientColors = [NSMutableArray array];
  NSArray *gradientColorsArray = DESafeArray(json[kGradientColorsKey]);
  for (id colorObj in gradientColorsArray) {
    NSDictionary *colorDict = DESafeDictionary(colorObj);
    if (colorDict) {
      [gradientColors addObject:[DEGradientColor fromDictionaryRepresentation:colorDict]];
    }
  }

  NSInteger fileVersion = [DESafeNumber(json[kFileVersionKey]) integerValue];

  return [[DDocumentColors alloc] initWithSolidColors:solidColors
                                       gradientColors:gradientColors
                                          fileVersion:fileVersion];
}

- (NSDictionary<NSString *, id> *)dictionaryRepresentation
{
  NSMutableArray<NSDictionary *> *solidColorsArray = [NSMutableArray arrayWithCapacity:self.solidColors.count];
  for (DEGradientColor *color in self.solidColors) {
    [solidColorsArray addObject:[color dictionaryRepresentation]];
  }

  NSMutableArray<NSDictionary *> *gradientColorsArray = [NSMutableArray arrayWithCapacity:self.gradientColors.count];
  for (DEGradientColor *color in self.gradientColors) {
    [gradientColorsArray addObject:[color dictionaryRepresentation]];
  }

  return @{
    kSolidColorsKey : solidColorsArray,
    kGradientColorsKey : gradientColorsArray,
    kFileVersionKey : @(self.fileVersion ?: kCurrentFileVersion),
  };
}

@end

NS_ASSUME_NONNULL_END
