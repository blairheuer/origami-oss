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

@interface DEReusePool<ObjectType> : NSObject

D_INIT_AND_NEW_UNAVAILABLE

/**
 Creates a new reuse pool with blocks that allow you to configure objects during various states of use.
 @param createBlock A block that will be called when the pool needs to create a new instance of the stored object
 @param dequeueBlock An optional block that will be called right before the object is dequeued, allowing you to configure
 the object before using it
 @param recycleBlock An optional block that will be called whenever an object is recycled, allowing for cleanup
 */
- (instancetype)initWithCreateBlock:(ObjectType (^)())createBlock
                       dequeueBlock:(nullable void (^)(ObjectType dequeuedObject))dequeueBlock
                       recycleBlock:(nullable void (^)(ObjectType recycledObject))recycleBlock
  NS_DESIGNATED_INITIALIZER;

/**
 This can be used to prefill the pool with a specified number of items
 */
- (void)warmPoolWithCount:(NSUInteger)count;

/**
 Call this to get an object from the pool
 */
- (ObjectType)dequeueObject;

/**
 Once done with an object, call this to return it to the reuse pool
 */
- (void)recycleObject:(ObjectType)object;

@end

NS_ASSUME_NONNULL_END
