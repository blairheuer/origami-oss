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

NS_ASSUME_NONNULL_BEGIN

@interface NSDictionary <__covariant KeyType, __covariant ObjectType>(DEAdditions)

- (NSDictionary<KeyType, id> *)mapObjects:(id _Nullable (^)(KeyType key, ObjectType obj, BOOL *stop))mapFn;
- (NSDictionary<id, ObjectType> *)mapKeys:(id _Nullable (^)(KeyType key, ObjectType obj, BOOL *stop))mapFn;

- (NSDictionary *)dictionaryByAddingDictionary:(NSDictionary *)dict;

- (instancetype)dictionaryWithAllowedKeys:(NSArray<KeyType> *)allowlist;

- (NSDictionary<KeyType, ObjectType> *)dictionaryByRemovingObjectForKey:(KeyType)key;

- (NSDictionary<KeyType, ObjectType> *)dictionaryBySettingObject:(ObjectType)object forKey:(KeyType)key;

/// Returns an array with "allKeys" of the dictionary ordered by its dependencies.
/// @param dependenciesBlock must return an array of the dependencies for each item in the dictionary.
- (NSArray<KeyType> *)orderDictionaryKeysByDependencies:(NSArray<KeyType> * (^)(ObjectType v))dependenciesBlock;

/// Applies a given block object to the entries of the dictionary, the call of this block is ordered by the dependencies.
/// @param block A block object to operate on entries in the dictionary.
/// @param dependenciesBlock must return an array of the dependencies for each item in the dictionary.
- (void)enumerateKeysAndObjects:(void (^)(KeyType key, ObjectType obj, BOOL *stop))block
                 byDependencies:(NSArray<KeyType> * (^)(ObjectType v))dependenciesBlock;

@end

NS_ASSUME_NONNULL_END
