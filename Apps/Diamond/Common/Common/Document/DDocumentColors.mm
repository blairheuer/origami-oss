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

#import "DDocumentColors.h"

#import <ModelSupport/DEModelHash.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DDocumentColors

- (instancetype)initWithSolidColors:(NSArray<DEGradientColor *> *)solidColors
                     gradientColors:(NSArray<DEGradientColor *> *)gradientColors
                        fileVersion:(NSInteger)fileVersion
{
  self = [super init];
  if (self) {
    _solidColors = [solidColors copy];
    _gradientColors = [gradientColors copy];
    _fileVersion = fileVersion;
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
  if (![object isKindOfClass:[DDocumentColors class]]) {
    return NO;
  }
  DDocumentColors *other = object;
  return DEModelObjectsEqual(_solidColors, other->_solidColors) &&
    DEModelObjectsEqual(_gradientColors, other->_gradientColors) && _fileVersion == other->_fileVersion;
}

- (NSUInteger)hash
{
  NSUInteger hash = DEModelHashCombine(0, _solidColors.hash);
  hash = DEModelHashCombine(hash, _gradientColors.hash);
  return DEModelHashCombine(hash, (NSUInteger)_fileVersion);
}

- (NSString *)description
{
  return [NSString stringWithFormat:@"%@ - \n\t solidColors: %@; \n\t gradientColors: %@; \n\t fileVersion: %td; \n",
                                    [super description],
                                    _solidColors,
                                    _gradientColors,
                                    _fileVersion];
}

@end

NS_ASSUME_NONNULL_END
