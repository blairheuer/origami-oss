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

NS_ASSUME_NONNULL_BEGIN

D_FINAL_CLASS
NS_SWIFT_SENDABLE
@interface DEPatchGraphSearchQuery : NSObject <NSCopying>

@property (nonatomic, readonly, copy) NSArray<NSNumber *> *filterCategories;
@property (nonatomic, readonly, copy) NSString *query;
@property (nullable, nonatomic, readonly, copy) NSNumber *layerId;
@property (nonatomic, readonly, copy) NSString *layerName;
@property (nonatomic, readonly, copy) NSArray<NSNumber *> *currentSearchResults;
@property (nonatomic, readonly) NSInteger searchIndex;
@property (nonatomic, readonly) BOOL isFocused;

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithFilterCategories:(NSArray<NSNumber *> *)filterCategories
                                   query:(NSString *)query
                                 layerId:(nullable NSNumber *)layerId
                               layerName:(NSString *)layerName
                    currentSearchResults:(NSArray<NSNumber *> *)currentSearchResults
                             searchIndex:(NSInteger)searchIndex
                               isFocused:(BOOL)isFocused NS_DESIGNATED_INITIALIZER NS_SWIFT_NONISOLATED;

@end

NS_ASSUME_NONNULL_END
