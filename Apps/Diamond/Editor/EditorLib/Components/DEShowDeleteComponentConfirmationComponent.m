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

#import "DEShowDeleteComponentConfirmationComponent.h"

#import <DEReportObjC/DEReportObjC.h>
#import <ModelSupport/DEModelHash.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DEShowDeleteComponentConfirmationComponent

- (instancetype)initWithName:(NSString *)name numberOfInstances:(NSUInteger)numberOfInstances
{
  DEReportMustFixIfNil(name, @"Expected `name` to be non-nil");
  self = [super init];
  if (self) {
    _name = [name copy];
    _numberOfInstances = numberOfInstances;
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
  if (![object isKindOfClass:[DEShowDeleteComponentConfirmationComponent class]]) {
    return NO;
  }
  DEShowDeleteComponentConfirmationComponent *other = object;
  return DEModelObjectsEqual(_name, other->_name) && _numberOfInstances == other->_numberOfInstances;
}

- (NSUInteger)hash
{
  NSUInteger hash = DEModelHashCombine(0, _name.hash);
  return DEModelHashCombine(hash, _numberOfInstances);
}

- (NSString *)description
{
  return [NSString stringWithFormat:@"%@ - \n\t name: %@; \n\t numberOfInstances: %@; \n",
                                    [super description],
                                    _name,
                                    @(_numberOfInstances)];
}

@end

NS_ASSUME_NONNULL_END
