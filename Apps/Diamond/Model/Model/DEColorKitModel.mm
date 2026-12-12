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

#import "DEColorKitModel.h"

#import <DEReportObjC/DEReportObjC.h>
#import <Model/DEColorStyleModel.h>
#import <Model/DEColorUsageStyle.h>
#import <ModelSupport/DEModelHash.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DEColorKitModel

- (instancetype)initWithVersion:(NSUInteger)version
                         colors:(NSDictionary<NSString *, DEColorStyleModel *> *)colors
                    colorUsages:(NSDictionary<NSString *, DEColorUsageStyle *> *)colorUsages
                        palette:(nullable NSArray<NSDictionary<NSString *, id> *> *)palette
{
  DEReportMustFixIfNil(colors, @"Expected `colors` to be non-nil");
  DEReportMustFixIfNil(colorUsages, @"Expected `colorUsages` to be non-nil");
  self = [super init];
  if (self) {
    _version = version;
    _colors = [colors copy];
    _colorUsages = [colorUsages copy];
    _palette = [palette copy];
  }
  return self;
}

- (id)copyWithZone:(nullable NSZone *)zone
{
  return self;
}

- (BOOL)isEqual:(id)object
{
  if (self == object) {
    return YES;
  }
  if (![object isKindOfClass:[DEColorKitModel class]]) {
    return NO;
  }
  DEColorKitModel *other = object;
  return _version == other->_version && DEModelObjectsEqual(_colors, other->_colors) &&
    DEModelObjectsEqual(_colorUsages, other->_colorUsages) && DEModelObjectsEqual(_palette, other->_palette);
}

- (NSUInteger)hash
{
  NSUInteger hash = DEModelHashCombine(0, _version);
  hash = DEModelHashCombine(hash, _colors.hash);
  hash = DEModelHashCombine(hash, _colorUsages.hash);
  return DEModelHashCombine(hash, _palette.hash);
}

- (NSString *)description
{
  return
    [NSString stringWithFormat:@"%@ - \n\t version: %tu; \n\t colors: %@; \n\t colorUsages: %@; \n\t palette: %@; \n",
                               [super description],
                               _version,
                               _colors,
                               _colorUsages,
                               _palette];
}

@end

NS_ASSUME_NONNULL_END
