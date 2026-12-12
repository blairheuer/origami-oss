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

#import "DEUpgradeReferences.h"

#import <DEReportObjC/DEReportObjC.h>
#import <Model/DComponentReference.h>
#import <ModelSupport/DEModelHash.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DEUpgradeReferences

- (instancetype)initWithFromPrototype:(NSString *)fromPrototype
               fromComponentReference:(DComponentReference *)fromComponentReference
                          toPrototype:(NSString *)toPrototype
                 toComponentReference:(DComponentReference *)toComponentReference
{
  DEReportMustFixIfNil(fromPrototype, @"Expected `fromPrototype` to be non-nil");
  DEReportMustFixIfNil(fromComponentReference, @"Expected `fromComponentReference` to be non-nil");
  DEReportMustFixIfNil(toPrototype, @"Expected `toPrototype` to be non-nil");
  DEReportMustFixIfNil(toComponentReference, @"Expected `toComponentReference` to be non-nil");
  self = [super init];
  if (self) {
    _fromPrototype = [fromPrototype copy];
    _fromComponentReference = [fromComponentReference copy];
    _toPrototype = [toPrototype copy];
    _toComponentReference = [toComponentReference copy];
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
  if (![object isKindOfClass:[DEUpgradeReferences class]]) {
    return NO;
  }
  DEUpgradeReferences *other = object;
  return DEModelObjectsEqual(_fromPrototype, other->_fromPrototype) &&
    DEModelObjectsEqual(_fromComponentReference, other->_fromComponentReference) &&
    DEModelObjectsEqual(_toPrototype, other->_toPrototype) &&
    DEModelObjectsEqual(_toComponentReference, other->_toComponentReference);
}

- (NSUInteger)hash
{
  NSUInteger hash = DEModelHashCombine(0, _fromPrototype.hash);
  hash = DEModelHashCombine(hash, _fromComponentReference.hash);
  hash = DEModelHashCombine(hash, _toPrototype.hash);
  return DEModelHashCombine(hash, _toComponentReference.hash);
}

- (NSString *)description
{
  return [NSString
    stringWithFormat:
      @"%@ - \n\t fromPrototype: %@; \n\t fromComponentReference: %@; \n\t toPrototype: %@; \n\t toComponentReference: %@; \n",
      [super description],
      _fromPrototype,
      _fromComponentReference,
      _toPrototype,
      _toComponentReference];
}

@end

NS_ASSUME_NONNULL_END
