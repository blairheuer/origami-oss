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

@interface NSArray <__covariant ObjectType>(DEAdditions)

- (nullable ObjectType)de_firstObjectPassingTest:(BOOL(NS_NOESCAPE ^)(ObjectType obj, NSUInteger idx, BOOL *stop))test;

/**
 Finds the next object that passes the test relative to the given object, in the specified direction, wrapping
 around to the front/back of the array if desired. An example use case is trying to find the next/previous
 applicable port from a given port.
 */
- (nullable ObjectType)firstObjectPassingTest:(BOOL(NS_NOESCAPE ^)(ObjectType obj, NSUInteger idx, BOOL *stop))test
                             relativeToObject:(ObjectType)relativeToObject
                                  inDirection:(BOOL)isForward
                                     wrapping:(BOOL)wrapping;

- (NSArray<ObjectType> *)objectsPassingTest:(BOOL(NS_NOESCAPE ^)(ObjectType obj, NSUInteger idx, BOOL *stop))test;
- (NSArray *)mapObjects:(id _Nullable(NS_NOESCAPE ^)(ObjectType obj, NSUInteger idx, BOOL *stop))mapFn;

- (BOOL)isEqualToArray:(NSArray *)otherArray withComparator:(BOOL (^)(id a, id b))compare;

- (NSArray *)map:(id _Nullable(NS_NOESCAPE ^)(ObjectType obj))mapFn;
- (NSArray *)reverseMap:(id _Nullable(NS_NOESCAPE ^)(ObjectType obj))mapFn;
- (NSSet *)mapToSet:(id _Nullable (^)(ObjectType obj))mapFn;

- (void)enumeratePairs:(void(NS_NOESCAPE ^)(ObjectType first, ObjectType second, BOOL *stop))block;

- (NSArray<ObjectType> *)filter:(BOOL(NS_NOESCAPE ^)(ObjectType obj))mapFn;

- (nullable id)reduce:(id _Nullable(NS_NOESCAPE ^ _Nullable)(id _Nullable prev, id _Nullable current, NSUInteger idx))
                        reduceFunction;
- (nullable id)reduce:(id _Nullable(NS_NOESCAPE ^ _Nullable)(id _Nullable prev, id _Nullable current, NSUInteger idx))
                        reduceFunction
          withInitial:(nullable id)initial;

/// Maps all objects into buckets using keyFn and returns a dictionary mapping those keys to arrays of their objects.
- (NSDictionary<id, NSArray<ObjectType> *> *)groupBy:(id _Nullable(NS_NOESCAPE ^)(ObjectType obj))keyFn;

/// Like groupBy, but subsquent objects with an existing key will trump previous values.
- (NSDictionary<id, ObjectType> *)indexBy:(id<NSCopying> _Nullable(NS_NOESCAPE ^)(ObjectType obj))indexFn;

/// Returns true or false based on if all the blocks return true. As soon as one returns false the result of this call is false
- (BOOL)all:(BOOL(NS_NOESCAPE ^)(ObjectType obj))allFn;

/// Returns true or false based on if ANY the blocks return true. As soon as one returns true the result of this call is true
- (BOOL)any:(BOOL(NS_NOESCAPE ^)(ObjectType obj))anyFn;

/// Returns the count of objects that pass the test
- (NSUInteger)de_countObjectsPassingTest:(BOOL(NS_NOESCAPE ^)(ObjectType obj))test;

@end

NS_ASSUME_NONNULL_END
