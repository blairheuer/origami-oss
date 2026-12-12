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

#import <Model/DEIdentifiable.h>
#import <Utils/DDefines.h>

NS_ASSUME_NONNULL_BEGIN

@interface DEDiffResult<__covariant T> : NSObject
@property (nonatomic, readonly, copy) NSSet<T> *added;
@property (nonatomic, readonly, copy) NSArray<id> *changed;
@property (nonatomic, readonly, copy) NSSet<T> *deleted;

D_INIT_AND_NEW_UNAVAILABLE

/**
 This method is for diffing models which have no ID, so there is only adding and deleting but not changing.
 */
+ (instancetype)diffResultForNonIdentifiableObjects:(NSArray<T> *)oldObjects newObjects:(NSArray<T> *)newObjects;

/**
 This method is for diffing models that conform with DEIdentifiable, so there is adding,
 deleting and changing is provided by the block
 */
+ (instancetype)diffResultForIdentifiableObjects:(NSArray<T> *)oldObjects
                                      newObjects:(NSArray<T> *)newObjects
                              changedObjectBlock:(id _Nullable (^)(T oldObj, T newObj))changedObjectBlock;

@end

NS_ASSUME_NONNULL_END
