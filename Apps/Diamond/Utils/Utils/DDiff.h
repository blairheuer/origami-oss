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
 Helper class to diff sets of objects to quickly find added/removed
 */
@interface DDiff<__covariant ObjectType> : NSObject
D_INIT_AND_NEW_UNAVAILABLE

@property (nonatomic, strong) NSSet<ObjectType> *added;
@property (nonatomic, strong) NSSet<ObjectType> *removed;

/**
 @param firstSet The base set to diff against, this is often the "old" objects.
 @param secondSet The second set is used to determine what is new in this set and what no longer exists from the firstSet.
 @returns An object that can be queried to find out which items were added in the secondSet and which items no longer exist in the firstSet.
 */
+ (instancetype)diff:(NSSet<ObjectType> *)firstSet with:(NSSet<ObjectType> *)secondSet;
@end

NS_ASSUME_NONNULL_END
