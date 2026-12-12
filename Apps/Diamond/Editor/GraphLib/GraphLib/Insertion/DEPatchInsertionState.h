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

#import <Foundation/Foundation.h>

#import <Utils/DDefines.h>

@class DEInsertionModel;

NS_ASSUME_NONNULL_BEGIN

D_FINAL_CLASS
@interface DEPatchInsertionState : NSObject <NSCopying>

@property (nonatomic, readonly, copy) DEInsertionModel *insertionModel;
@property (nonatomic, readonly) BOOL isSuggestedPatch;
@property (nonatomic, readonly) BOOL autolayoutInsertedPatches;
@property (nonatomic, readonly, copy) NSArray<NSNumber *> *insertedPatchIdentifiers;

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithInsertionModel:(DEInsertionModel *)insertionModel
                      isSuggestedPatch:(BOOL)isSuggestedPatch
             autolayoutInsertedPatches:(BOOL)autolayoutInsertedPatches
              insertedPatchIdentifiers:(NSArray<NSNumber *> *)insertedPatchIdentifiers NS_DESIGNATED_INITIALIZER
  NS_SWIFT_NONISOLATED;

@end

NS_ASSUME_NONNULL_END
