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

/**
 * Represents categories for Component Libraries in the store.
 */
D_FINAL_CLASS
NS_SWIFT_SENDABLE
@interface DEComponentStoreCategoryModel : NSObject <NSCopying>

/**
 * The actual name of the category. (e.g. "Views", "Design Systems", etc.)
 */
@property (nonatomic, readonly, copy) NSString *name;
/**
 * Unique identifier for the category. Typically a long integer, but as a string. Use this in graphQL params when updating categories for a library.
 */
@property (nonatomic, readonly, copy) NSString *identifier;

D_INIT_AND_NEW_UNAVAILABLE

/**
 * @param name The actual name of the category. (e.g. "Views", "Design Systems", etc.)
 * @param identifier Unique identifier for the category. Typically a long integer, but as a string. Use this in graphQL params when updating categories for a library.
 */
- (instancetype)initWithName:(NSString *)name
                  identifier:(NSString *)identifier NS_DESIGNATED_INITIALIZER NS_SWIFT_NONISOLATED;

@end

NS_ASSUME_NONNULL_END
