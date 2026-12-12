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

#import <Model/DEIdentifierMap.h>
#import <Model/DIdentifierMutableDictionary.h>

@class DEComponent;
@class DEPatchContainer;
@class DEResourceInfo;
@class DEValue;

NS_ASSUME_NONNULL_BEGIN

@interface DEPatchAndValuesModel : NSObject <NSCopying>

+ (instancetype)modelWithPatch:(DEPatchContainer *)patch andValues:(nullable DIdentifierDictionary<DEValue *> *)values;

+ (instancetype)modelWithPatch:(DEPatchContainer *)patch
                     andValues:(nullable DIdentifierDictionary<DEValue *> *)values
                     resources:(nullable NSArray<DEResourceInfo *> *)resources;

@property (nonatomic, readonly, copy) DEComponent *patch;

@property (nonatomic, readonly, copy) DIdentifierDictionary<DEValue *> *values;

@property (nonatomic, readonly, copy) NSArray<DEResourceInfo *> *resources;

// This will call -copyByChangingAllIdentifiersRecursivelyWithMap: with patch.changedIdentifierMap
- (instancetype)copyByChangingAllIdentifiersRecursively;

// This can be used when we also need to remap other identifiers related to this patch
- (instancetype)copyByChangingAllIdentifiersRecursivelyWithMap:(DEIdentifierMap)map;

- (BOOL)isEqualToPatchAndValues:(nullable DEPatchAndValuesModel *)other;

@end

NS_ASSUME_NONNULL_END
