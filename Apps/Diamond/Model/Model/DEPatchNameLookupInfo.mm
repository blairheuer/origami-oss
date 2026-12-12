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

#import "DEPatchNameLookupInfo.h"

#import <DEReportObjC/DEReportObjC.h>
#import <Model/DETypeInfo.h>
#import <ModelSupport/DEModelHash.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DEPatchNameLookupInfo

- (instancetype)initWithName:(NSString *)name prototype:(NSString *)prototype typeInfo:(DETypeInfo *)typeInfo
{
  DEReportMustFixIfNil(name, @"Expected `name` to be non-nil");
  DEReportMustFixIfNil(prototype, @"Expected `prototype` to be non-nil");
  DEReportMustFixIfNil(typeInfo, @"Expected `typeInfo` to be non-nil");
  self = [super init];
  if (self) {
    _name = [name copy];
    _prototype = [prototype copy];
    _typeInfo = [typeInfo copy];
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
  if (![object isKindOfClass:[DEPatchNameLookupInfo class]]) {
    return NO;
  }
  DEPatchNameLookupInfo *other = object;
  return DEModelObjectsEqual(_name, other->_name) && DEModelObjectsEqual(_prototype, other->_prototype) &&
    DEModelObjectsEqual(_typeInfo, other->_typeInfo);
}

- (NSUInteger)hash
{
  NSUInteger hash = DEModelHashCombine(0, _name.hash);
  hash = DEModelHashCombine(hash, _prototype.hash);
  return DEModelHashCombine(hash, _typeInfo.hash);
}

- (NSString *)description
{
  return [NSString stringWithFormat:@"%@ - \n\t name: %@; \n\t prototype: %@; \n\t typeInfo: %@; \n",
                                    [super description],
                                    _name,
                                    _prototype,
                                    _typeInfo];
}

@end

NS_ASSUME_NONNULL_END
