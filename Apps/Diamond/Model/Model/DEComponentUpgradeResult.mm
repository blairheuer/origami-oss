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

#import "DEComponentUpgradeResult.h"

#import <DEReportObjC/DEReportObjC.h>
#import <Model/DEPatchModel.h>
#import <Model/DEValue.h>
#import <ModelSupport/DEModelHash.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DEComponentUpgradeResult

- (instancetype)initWithUpgradedRootPatch:(DEPatchContainer *)upgradedRootPatch
                          portValuesToAdd:(DIdentifierDictionary<DEValue *> *)portValuesToAdd
                       portValuesToRemove:(NSSet<NSNumber *> *)portValuesToRemove
{
  DEReportMustFixIfNil(upgradedRootPatch, @"Expected `upgradedRootPatch` to be non-nil");
  DEReportMustFixIfNil(portValuesToAdd, @"Expected `portValuesToAdd` to be non-nil");
  DEReportMustFixIfNil(portValuesToRemove, @"Expected `portValuesToRemove` to be non-nil");
  if ((self = [super init])) {
    _upgradedRootPatch = [upgradedRootPatch copy];
    _portValuesToAdd = [portValuesToAdd copy];
    _portValuesToRemove = [portValuesToRemove copy];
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
  if (![object isKindOfClass:[DEComponentUpgradeResult class]]) {
    return NO;
  }
  DEComponentUpgradeResult *other = object;
  return DEModelObjectsEqual(_upgradedRootPatch, other->_upgradedRootPatch) &&
    DEModelObjectsEqual(_portValuesToAdd, other->_portValuesToAdd) &&
    DEModelObjectsEqual(_portValuesToRemove, other->_portValuesToRemove);
}

- (NSUInteger)hash
{
  NSUInteger hash = DEModelHashCombine(0, _upgradedRootPatch.hash);
  hash = DEModelHashCombine(hash, _portValuesToAdd.hash);
  return DEModelHashCombine(hash, _portValuesToRemove.hash);
}

- (NSString *)description
{
  return [NSString
    stringWithFormat:@"%@ - \n\t upgradedRootPatch: %@; \n\t portValuesToAdd: %@; \n\t portValuesToRemove: %@; \n",
                     [super description],
                     _upgradedRootPatch,
                     _portValuesToAdd,
                     _portValuesToRemove];
}

@end

NS_ASSUME_NONNULL_END
