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

#import "DEFormRadioButtonOption.h"

#import <DEReportObjC/DEReportObjC.h>
#import <ModelSupport/DEModelHash.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DEFormRadioButtonOption

- (instancetype)initWithValue:(id)value title:(NSString *)title subtitle:(nullable NSString *)subtitle
{
  DEReportMustFixIfNil(value, @"Expected `value` to be non-nil");
  DEReportMustFixIfNil(title, @"Expected `title` to be non-nil");
  self = [super init];
  if (self) {
    _value = [value copy];
    _title = [title copy];
    _subtitle = [subtitle copy];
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
  if (![object isKindOfClass:[DEFormRadioButtonOption class]]) {
    return NO;
  }
  DEFormRadioButtonOption *other = object;
  return DEModelObjectsEqual(_value, other->_value) && DEModelObjectsEqual(_title, other->_title) &&
    DEModelObjectsEqual(_subtitle, other->_subtitle);
}

- (NSUInteger)hash
{
  NSUInteger hash = DEModelHashCombine(0, [_value hash]);
  hash = DEModelHashCombine(hash, _title.hash);
  return DEModelHashCombine(hash, _subtitle.hash);
}

- (NSString *)description
{
  return [NSString stringWithFormat:@"%@ - \n\t value: %@; \n\t title: %@; \n\t subtitle: %@; \n",
                                    [super description],
                                    _value,
                                    _title,
                                    _subtitle];
}

@end

NS_ASSUME_NONNULL_END
