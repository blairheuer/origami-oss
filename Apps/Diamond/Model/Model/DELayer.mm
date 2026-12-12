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

#import "DELayer.h"

#import <DEReportObjC/DEReportObjC.h>
#import <ModelSupport/DEModelHash.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DELayer

- (instancetype)initWithIdentifier:(DEIdentifier)identifier
                         sublayers:(NSArray<DELayer *> *)sublayers
                      maskedLayers:(NSArray<DELayer *> *)maskedLayers
{
  DEReportMustFixIfNil(sublayers, @"Expected `sublayers` to be non-nil");
  DEReportMustFixIfNil(maskedLayers, @"Expected `maskedLayers` to be non-nil");
  self = [super init];
  if (self) {
    _identifier = identifier;
    _sublayers = [sublayers copy];
    _maskedLayers = [maskedLayers copy];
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
  if (![object isKindOfClass:[DELayer class]]) {
    return NO;
  }
  DELayer *other = object;
  return _identifier == other->_identifier && DEModelObjectsEqual(_sublayers, other->_sublayers) &&
    DEModelObjectsEqual(_maskedLayers, other->_maskedLayers);
}

- (NSUInteger)hash
{
  NSUInteger hash = DEModelHashCombine(0, DEModelHashUInt64(_identifier));
  hash = DEModelHashCombine(hash, _sublayers.hash);
  return DEModelHashCombine(hash, _maskedLayers.hash);
}

- (NSString *)description
{
  return [NSString stringWithFormat:@"%@ - \n\t identifier: %llu; \n\t sublayers: %@; \n\t maskedLayers: %@; \n",
                                    [super description],
                                    static_cast<unsigned long long>(_identifier),
                                    _sublayers,
                                    _maskedLayers];
}

@end

NS_ASSUME_NONNULL_END
