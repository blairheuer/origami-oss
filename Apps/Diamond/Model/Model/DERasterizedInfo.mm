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

#import "DERasterizedInfo.h"

#import <DEReportObjC/DEReportObjC.h>
#import <ModelSupport/DEModelHash.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DERasterizedInfo

- (instancetype)initWithData:(NSData *)data
        resourcesIdentifiers:(NSSet<NSNumber *> *)resourcesIdentifiers
                     version:(NSInteger)version
{
  DEReportMustFixIfNil(data, @"Expected `data` to be non-nil");
  DEReportMustFixIfNil(resourcesIdentifiers, @"Expected `resourcesIdentifiers` to be non-nil");
  self = [super init];
  if (self) {
    _data = [data copy];
    _resourcesIdentifiers = [resourcesIdentifiers copy];
    _version = version;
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
  if (![object isKindOfClass:[DERasterizedInfo class]]) {
    return NO;
  }
  DERasterizedInfo *other = object;
  return DEModelObjectsEqual(_data, other->_data) &&
    DEModelObjectsEqual(_resourcesIdentifiers, other->_resourcesIdentifiers) && _version == other->_version;
}

- (NSUInteger)hash
{
  NSUInteger hash = DEModelHashCombine(0, _data.hash);
  hash = DEModelHashCombine(hash, _resourcesIdentifiers.hash);
  return DEModelHashCombine(hash, static_cast<NSUInteger>(_version));
}

- (NSString *)description
{
  return [NSString stringWithFormat:@"%@ - \n\t data: %@; \n\t resourcesIdentifiers: %@; \n\t version: %td; \n",
                                    [super description],
                                    _data,
                                    _resourcesIdentifiers,
                                    _version];
}

@end

NS_ASSUME_NONNULL_END
