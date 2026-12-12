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

#import "DComponentReference.h"

#import <DEReportObjC/DEReportObjC.h>
#import <ModelSupport/DEModelHash.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DComponentReference

- (instancetype)initWithMainUUID:(DComponentReferenceMainUUID *)mainUUID
                      sourceUUID:(DComponentReferenceSourceUUID *)sourceUUID
                     versionUUID:(DComponentReferenceVersionUUID *)versionUUID
                 legacyPrototype:(nullable NSString *)legacyPrototype
{
  DEReportMustFixIfNil(mainUUID, @"Expected `mainUUID` to be non-nil");
  DEReportMustFixIfNil(sourceUUID, @"Expected `sourceUUID` to be non-nil");
  DEReportMustFixIfNil(versionUUID, @"Expected `versionUUID` to be non-nil");
  self = [super init];
  if (self) {
    _mainUUID = [mainUUID copy];
    _sourceUUID = [sourceUUID copy];
    _versionUUID = [versionUUID copy];
    _legacyPrototype = [legacyPrototype copy];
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
  if (![object isKindOfClass:[DComponentReference class]]) {
    return NO;
  }
  DComponentReference *other = object;
  return DEModelObjectsEqual(_mainUUID, other->_mainUUID) && DEModelObjectsEqual(_sourceUUID, other->_sourceUUID) &&
    DEModelObjectsEqual(_versionUUID, other->_versionUUID) &&
    DEModelObjectsEqual(_legacyPrototype, other->_legacyPrototype);
}

- (NSUInteger)hash
{
  NSUInteger hash = DEModelHashCombine(0, _mainUUID.hash);
  hash = DEModelHashCombine(hash, _sourceUUID.hash);
  hash = DEModelHashCombine(hash, _versionUUID.hash);
  return DEModelHashCombine(hash, _legacyPrototype.hash);
}

- (NSString *)description
{
  return [NSString
    stringWithFormat:@"%@ - \n\t mainUUID: %@; \n\t sourceUUID: %@; \n\t versionUUID: %@; \n\t legacyPrototype: %@; \n",
                     [super description],
                     _mainUUID,
                     _sourceUUID,
                     _versionUUID,
                     _legacyPrototype];
}

@end

NS_ASSUME_NONNULL_END
