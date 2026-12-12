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

@interface NSEnumerator (DEAdditions)

/// Returns the first object that passes the test
- (nullable id)de_firstObjectPassingTest:(BOOL(NS_NOESCAPE ^)(id obj))test;

/// Returns YES if all objects pass the test. Returns YES for empty enumerators.
- (BOOL)all:(BOOL(NS_NOESCAPE ^)(id obj))test;

/// Returns YES if any object passes the test. Returns NO for empty enumerators.
- (BOOL)any:(BOOL(NS_NOESCAPE ^)(id obj))test;

/// Returns the count of objects that pass the test
- (NSUInteger)countObjectsPassingTest:(BOOL(NS_NOESCAPE ^)(id obj))test;

/// Returns an array of all objects that pass the test
- (NSArray *)filter:(BOOL(NS_NOESCAPE ^)(id obj))test;

@end

NS_ASSUME_NONNULL_END
