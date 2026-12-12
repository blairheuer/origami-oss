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

#import "DEComponentStoreComponentInfoModel.h"

#import <DEReportObjC/DEReportObjC.h>
#import <ModelSupport/DEModelHash.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DEComponentStoreComponentInfoModel

- (instancetype)initWithName:(NSString *)name
                  identifier:(NSString *)identifier
                   patchType:(DEComponentInfoModelPatchType)patchType
                releaseNotes:(nullable NSString *)releaseNotes
{
  DEReportMustFixIfNil(name, @"Expected `name` to be non-nil");
  DEReportMustFixIfNil(identifier, @"Expected `identifier` to be non-nil");
  self = [super init];
  if (self) {
    _name = [name copy];
    _identifier = [identifier copy];
    _patchType = patchType;
    _releaseNotes = [releaseNotes copy];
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
  if (![object isKindOfClass:[DEComponentStoreComponentInfoModel class]]) {
    return NO;
  }
  DEComponentStoreComponentInfoModel *other = object;
  return DEModelObjectsEqual(_name, other->_name) && DEModelObjectsEqual(_identifier, other->_identifier) &&
    _patchType == other->_patchType && DEModelObjectsEqual(_releaseNotes, other->_releaseNotes);
}

- (NSUInteger)hash
{
  NSUInteger hash = DEModelHashCombine(0, _name.hash);
  hash = DEModelHashCombine(hash, _identifier.hash);
  hash = DEModelHashCombine(hash, _patchType);
  return DEModelHashCombine(hash, _releaseNotes.hash);
}

- (NSString *)description
{
  return [NSString
    stringWithFormat:@"%@ - \n\t name: %@; \n\t identifier: %@; \n\t patchType: %lu; \n\t releaseNotes: %@; \n",
                     [super description],
                     _name,
                     _identifier,
                     static_cast<unsigned long>(_patchType),
                     _releaseNotes];
}

@end

NS_ASSUME_NONNULL_END
