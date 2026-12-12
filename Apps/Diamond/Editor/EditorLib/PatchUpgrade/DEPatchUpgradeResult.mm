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

#import "DEPatchUpgradeResult.h"

#import <DEReportObjC/DEReportObjC.h>
#import <EditorModel/DEInsertionModel.h>
#import <Model/DEPatchModel.h>
#import <ModelSupport/DEModelHash.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DEPatchUpgradeResult

- (instancetype)initWithUpgradedPatch:(nullable DEPatchInstance *)upgradedPatch
  currentContainerInsertionModelWithUpgrades:(DEInsertionModel *)currentContainerInsertionModelWithUpgrades
{
  DEReportMustFixIfNil(currentContainerInsertionModelWithUpgrades,
                       @"Expected `currentContainerInsertionModelWithUpgrades` to be non-nil");
  self = [super init];
  if (self) {
    _upgradedPatch = [upgradedPatch copy];
    _currentContainerInsertionModelWithUpgrades = [currentContainerInsertionModelWithUpgrades copy];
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
  if (![object isKindOfClass:[DEPatchUpgradeResult class]]) {
    return NO;
  }
  DEPatchUpgradeResult *other = object;
  return DEModelObjectsEqual(_upgradedPatch, other->_upgradedPatch) &&
    DEModelObjectsEqual(_currentContainerInsertionModelWithUpgrades,
                        other->_currentContainerInsertionModelWithUpgrades);
}

- (NSUInteger)hash
{
  NSUInteger hash = DEModelHashCombine(0, _upgradedPatch.hash);
  return DEModelHashCombine(hash, _currentContainerInsertionModelWithUpgrades.hash);
}

- (NSString *)description
{
  return
    [NSString stringWithFormat:@"%@ - \n\t upgradedPatch: %@; \n\t currentContainerInsertionModelWithUpgrades: %@; \n",
                               [super description],
                               _upgradedPatch,
                               _currentContainerInsertionModelWithUpgrades];
}

@end

NS_ASSUME_NONNULL_END
