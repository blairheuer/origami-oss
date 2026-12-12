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

#import "DELayerToPatchesState.h"

#import <DEReportObjC/DEReportObjC.h>
#import <ModelSupport/DEModelHash.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DELayerToPatchesState

- (instancetype)initWithAssociationModelsByLayerID:
                  (DIdentifierDictionary<NSSet<DELayerPatchAssociationModel *> *> *)associationModelsByLayerID
                     invalidLayerAssociationModels:
                       (NSSet<DELayerPatchAssociationModel *> *)invalidLayerAssociationModels
{
  DEReportMustFixIfNil(associationModelsByLayerID, @"Expected `associationModelsByLayerID` to be non-nil");
  DEReportMustFixIfNil(invalidLayerAssociationModels, @"Expected `invalidLayerAssociationModels` to be non-nil");
  self = [super init];
  if (self) {
    _associationModelsByLayerID = [associationModelsByLayerID copy];
    _invalidLayerAssociationModels = [invalidLayerAssociationModels copy];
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
  if (![object isKindOfClass:[DELayerToPatchesState class]]) {
    return NO;
  }
  DELayerToPatchesState *other = object;
  return DEModelObjectsEqual(_associationModelsByLayerID, other->_associationModelsByLayerID) &&
    DEModelObjectsEqual(_invalidLayerAssociationModels, other->_invalidLayerAssociationModels);
}

- (NSUInteger)hash
{
  NSUInteger hash = DEModelHashCombine(0, _associationModelsByLayerID.hash);
  return DEModelHashCombine(hash, _invalidLayerAssociationModels.hash);
}

- (NSString *)description
{
  return
    [NSString stringWithFormat:@"%@ - \n\t associationModelsByLayerID: %@; \n\t invalidLayerAssociationModels: %@; \n",
                               [super description],
                               _associationModelsByLayerID,
                               _invalidLayerAssociationModels];
}

@end

NS_ASSUME_NONNULL_END
