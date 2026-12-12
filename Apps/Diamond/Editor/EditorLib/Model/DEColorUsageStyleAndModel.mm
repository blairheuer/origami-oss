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

#import "DEColorUsageStyleAndModel.h"

#import <DEReportObjC/DEReportObjC.h>
#import <Model/DEColorStyleModel.h>
#import <Model/DEColorUsageStyle.h>
#import <ModelSupport/DEModelHash.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DEColorUsageStyleAndModel

- (instancetype)initWithUsageStyle:(DEColorUsageStyle *)usageStyle styleModel:(DEColorStyleModel *)styleModel
{
  DEReportMustFixIfNil(usageStyle, @"Expected `usageStyle` to be non-nil");
  DEReportMustFixIfNil(styleModel, @"Expected `styleModel` to be non-nil");
  self = [super init];
  if (self) {
    _usageStyle = [usageStyle copy];
    _styleModel = [styleModel copy];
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
  if (![object isKindOfClass:[DEColorUsageStyleAndModel class]]) {
    return NO;
  }
  DEColorUsageStyleAndModel *other = object;
  return DEModelObjectsEqual(_usageStyle, other->_usageStyle) && DEModelObjectsEqual(_styleModel, other->_styleModel);
}

- (NSUInteger)hash
{
  NSUInteger hash = DEModelHashCombine(0, _usageStyle.hash);
  return DEModelHashCombine(hash, _styleModel.hash);
}

- (NSString *)description
{
  return [NSString stringWithFormat:@"%@ - \n\t usageStyle: %@; \n\t styleModel: %@; \n",
                                    [super description],
                                    _usageStyle,
                                    _styleModel];
}

@end

NS_ASSUME_NONNULL_END
