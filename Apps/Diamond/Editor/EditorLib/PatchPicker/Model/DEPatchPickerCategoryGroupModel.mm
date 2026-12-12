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

#import "DEPatchPickerCategoryGroupModel.h"

#import <DEReportObjC/DEReportObjC.h>
#import <ModelSupport/DEModelHash.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DEPatchPickerCategoryGroupModel

- (instancetype)initWithName:(NSString *)name items:(NSArray<DEPatchPickerItemModel *> *)items
{
  DEReportMustFixIfNil(name, @"Expected `name` to be non-nil");
  DEReportMustFixIfNil(items, @"Expected `items` to be non-nil");
  self = [super init];
  if (self) {
    _name = [name copy];
    _items = [items copy];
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
  if (![object isKindOfClass:[DEPatchPickerCategoryGroupModel class]]) {
    return NO;
  }
  DEPatchPickerCategoryGroupModel *other = object;
  return DEModelObjectsEqual(_name, other->_name) && DEModelObjectsEqual(_items, other->_items);
}

- (NSUInteger)hash
{
  NSUInteger hash = DEModelHashCombine(0, _name.hash);
  return DEModelHashCombine(hash, _items.hash);
}

- (NSString *)description
{
  return [NSString stringWithFormat:@"%@ - \n\t name: %@; \n\t items: %@; \n", [super description], _name, _items];
}

@end

NS_ASSUME_NONNULL_END
