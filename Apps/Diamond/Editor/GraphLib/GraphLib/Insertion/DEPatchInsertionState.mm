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

#import "DEPatchInsertionState.h"

#import <DEReportObjC/DEReportObjC.h>
#import <EditorModel/DEInsertionModel.h>
#import <ModelSupport/DEModelHash.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DEPatchInsertionState

- (instancetype)initWithInsertionModel:(DEInsertionModel *)insertionModel
                      isSuggestedPatch:(BOOL)isSuggestedPatch
             autolayoutInsertedPatches:(BOOL)autolayoutInsertedPatches
              insertedPatchIdentifiers:(NSArray<NSNumber *> *)insertedPatchIdentifiers
{
  DEReportMustFixIfNil(insertionModel, @"Expected `insertionModel` to be non-nil");
  DEReportMustFixIfNil(insertedPatchIdentifiers, @"Expected `insertedPatchIdentifiers` to be non-nil");
  self = [super init];
  if (self) {
    _insertionModel = [insertionModel copy];
    _isSuggestedPatch = isSuggestedPatch;
    _autolayoutInsertedPatches = autolayoutInsertedPatches;
    _insertedPatchIdentifiers = [insertedPatchIdentifiers copy];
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
  if (![object isKindOfClass:[DEPatchInsertionState class]]) {
    return NO;
  }
  DEPatchInsertionState *other = object;
  return DEModelObjectsEqual(_insertionModel, other->_insertionModel) &&
    _isSuggestedPatch == other->_isSuggestedPatch && _autolayoutInsertedPatches == other->_autolayoutInsertedPatches &&
    DEModelObjectsEqual(_insertedPatchIdentifiers, other->_insertedPatchIdentifiers);
}

- (NSUInteger)hash
{
  NSUInteger hash = DEModelHashCombine(0, _insertionModel.hash);
  hash = DEModelHashCombine(hash, _isSuggestedPatch);
  hash = DEModelHashCombine(hash, _autolayoutInsertedPatches);
  return DEModelHashCombine(hash, _insertedPatchIdentifiers.hash);
}

- (NSString *)description
{
  return [NSString
    stringWithFormat:
      @"%@ - \n\t insertionModel: %@; \n\t isSuggestedPatch: %d; \n\t autolayoutInsertedPatches: %d; \n\t insertedPatchIdentifiers: %@; \n",
      [super description],
      _insertionModel,
      _isSuggestedPatch,
      _autolayoutInsertedPatches,
      _insertedPatchIdentifiers];
}

@end

NS_ASSUME_NONNULL_END
