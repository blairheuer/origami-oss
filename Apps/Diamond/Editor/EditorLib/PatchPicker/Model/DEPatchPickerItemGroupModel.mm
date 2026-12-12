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

#import "DEPatchPickerItemGroupModel.h"

#import <DEReportObjC/DEReportObjC.h>
#import <ModelSupport/DEModelHash.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DEPatchPickerItemGroupModel

- (instancetype)initWithName:(NSString *)name
             groupCategories:(NSArray<DEPatchPickerCategoryGroupModel *> *)groupCategories
{
  DEReportMustFixIfNil(name, @"Expected `name` to be non-nil");
  DEReportMustFixIfNil(groupCategories, @"Expected `groupCategories` to be non-nil");
  self = [super init];
  if (self) {
    _name = [name copy];
    _groupCategories = [groupCategories copy];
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
  if (![object isKindOfClass:[DEPatchPickerItemGroupModel class]]) {
    return NO;
  }
  DEPatchPickerItemGroupModel *other = object;
  return DEModelObjectsEqual(_name, other->_name) && DEModelObjectsEqual(_groupCategories, other->_groupCategories);
}

- (NSUInteger)hash
{
  NSUInteger hash = DEModelHashCombine(0, _name.hash);
  return DEModelHashCombine(hash, _groupCategories.hash);
}

- (NSString *)description
{
  return [NSString
    stringWithFormat:@"%@ - \n\t name: %@; \n\t groupCategories: %@; \n", [super description], _name, _groupCategories];
}

@end

NS_ASSUME_NONNULL_END
