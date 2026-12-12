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

#import "DESystemMakerCompositionBundle.h"

#import <DEReportObjC/DEReportObjC.h>
#import <Model/DEComposition.h>
#import <ModelSupport/DEModelHash.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DESystemMakerCompositionBundle

- (instancetype)initWithComposition:(DEComposition *)composition
                         rootValues:(DIdentifierDictionary<DEValue *> *)rootValues
                      rootResources:(DIdentifierDictionary<DEResourceInfo *> *)rootResources
              allDocumentComponents:(NSDictionary<NSString *, DEComponentAndValues *> *)allDocumentComponents
{
  DEReportMustFixIfNil(composition, @"Expected `composition` to be non-nil");
  DEReportMustFixIfNil(rootValues, @"Expected `rootValues` to be non-nil");
  DEReportMustFixIfNil(rootResources, @"Expected `rootResources` to be non-nil");
  DEReportMustFixIfNil(allDocumentComponents, @"Expected `allDocumentComponents` to be non-nil");
  self = [super init];
  if (!self) {
    return nil;
  }

  _composition = [composition copy];
  _rootValues = [rootValues copy];
  _rootResources = [rootResources copy];
  _allDocumentComponentsOfTheComposition = [allDocumentComponents copy];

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
  if (![object isKindOfClass:[DESystemMakerCompositionBundle class]]) {
    return NO;
  }
  DESystemMakerCompositionBundle *other = object;
  return DEModelObjectsEqual(_composition, other->_composition) &&
    DEModelObjectsEqual(_rootValues, other->_rootValues) &&
    DEModelObjectsEqual(_rootResources, other->_rootResources) &&
    DEModelObjectsEqual(_allDocumentComponentsOfTheComposition, other->_allDocumentComponentsOfTheComposition);
}

- (NSUInteger)hash
{
  NSUInteger hash = DEModelHashCombine(0, _composition.hash);
  hash = DEModelHashCombine(hash, _rootValues.hash);
  hash = DEModelHashCombine(hash, _rootResources.hash);
  return DEModelHashCombine(hash, _allDocumentComponentsOfTheComposition.hash);
}

- (NSString *)description
{
  return [NSString
    stringWithFormat:
      @"%@ - \n\t composition: %@; \n\t rootValues: %@; \n\t rootResources: %@; \n\t allDocumentComponentsOfTheComposition: %@; \n",
      [super description],
      _composition,
      _rootValues,
      _rootResources,
      _allDocumentComponentsOfTheComposition];
}

@end

NS_ASSUME_NONNULL_END
