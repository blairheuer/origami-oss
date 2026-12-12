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

#import "DEPatchPickerItemModelIdentifier.h"

#import <DEReportObjC/DEReportObjC.h>
#import <ModelSupport/DEModelHash.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DEPatchPickerItemModelIdentifier

- (instancetype)initWithSource:(NSString *)source
                      category:(NSString *)category
                          name:(NSString *)name
                     prototype:(NSString *)prototype
                      subtitle:(nullable NSString *)subtitle
{
  DEReportMustFixIfNil(source, @"Expected `source` to be non-nil");
  DEReportMustFixIfNil(category, @"Expected `category` to be non-nil");
  DEReportMustFixIfNil(name, @"Expected `name` to be non-nil");
  DEReportMustFixIfNil(prototype, @"Expected `prototype` to be non-nil");
  self = [super init];
  if (self) {
    _source = [source copy];
    _category = [category copy];
    _name = [name copy];
    _prototype = [prototype copy];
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
  if (![object isKindOfClass:[DEPatchPickerItemModelIdentifier class]]) {
    return NO;
  }
  DEPatchPickerItemModelIdentifier *other = object;
  return DEModelObjectsEqual(_source, other->_source) && DEModelObjectsEqual(_category, other->_category) &&
    DEModelObjectsEqual(_name, other->_name) && DEModelObjectsEqual(_prototype, other->_prototype) &&
    DEModelObjectsEqual(_subtitle, other->_subtitle);
}

- (NSUInteger)hash
{
  NSUInteger hash = DEModelHashCombine(0, _source.hash);
  hash = DEModelHashCombine(hash, _category.hash);
  hash = DEModelHashCombine(hash, _name.hash);
  hash = DEModelHashCombine(hash, _prototype.hash);
  return DEModelHashCombine(hash, _subtitle.hash);
}

- (NSString *)description
{
  return
    [NSString stringWithFormat:
                @"%@ - \n\t source: %@; \n\t category: %@; \n\t name: %@; \n\t prototype: %@; \n\t subtitle: %@; \n",
                [super description],
                _source,
                _category,
                _name,
                _prototype,
                _subtitle];
}

@end

NS_ASSUME_NONNULL_END
