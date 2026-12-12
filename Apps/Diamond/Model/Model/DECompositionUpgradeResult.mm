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

#import "DECompositionUpgradeResult.h"

#import <DEReportObjC/DEReportObjC.h>
#import <Model/DEComposition.h>
#import <Model/DEValue.h>
#import <ModelSupport/DEModelHash.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DECompositionUpgradeResult

- (instancetype)initWithComposition:(DEComposition *)composition
                    portValuesToAdd:(DIdentifierDictionary<DEValue *> *)portValuesToAdd
                 portValuesToRemove:(NSSet<NSNumber *> *)portValuesToRemove
{
  DEReportMustFixIfNil(composition, @"Expected `composition` to be non-nil");
  DEReportMustFixIfNil(portValuesToAdd, @"Expected `portValuesToAdd` to be non-nil");
  DEReportMustFixIfNil(portValuesToRemove, @"Expected `portValuesToRemove` to be non-nil");
  self = [super init];
  if (self) {
    _composition = [composition copy];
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
  if (![object isKindOfClass:[DECompositionUpgradeResult class]]) {
    return NO;
  }
  DECompositionUpgradeResult *other = object;
  return DEModelObjectsEqual(_composition, other->_composition) &&
    DEModelObjectsEqual(_portValuesToAdd, other->_portValuesToAdd) &&
    DEModelObjectsEqual(_portValuesToRemove, other->_portValuesToRemove);
}

- (NSUInteger)hash
{
  NSUInteger hash = DEModelHashCombine(0, _composition.hash);
  hash = DEModelHashCombine(hash, _portValuesToAdd.hash);
  return DEModelHashCombine(hash, _portValuesToRemove.hash);
}

- (NSString *)description
{
  return
    [NSString stringWithFormat:@"%@ - \n\t composition: %@; \n\t portValuesToAdd: %@; \n\t portValuesToRemove: %@; \n",
                               [super description],
                               _composition,
                               _portValuesToAdd,
                               _portValuesToRemove];
}

@end

NS_ASSUME_NONNULL_END
