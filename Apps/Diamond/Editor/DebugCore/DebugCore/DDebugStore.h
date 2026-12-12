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

/**
 Helper object to store debug state. In builds where debug commands are disabled this will be nil.
 Objects stored here will be held weakly
 */
@interface DDebugStore : NSObject

// Using objects directly
- (id)objectForKeyedSubscript:(id)key;
- (void)setObject:(id)obj forKeyedSubscript:(id)key;

// Helper methods to use arrays per key.
// N.B. The arrays are weak and stored in NSHashTable so ordering isn't persisted
- (void)addObjectToArray:(id)obj forKey:(id)key;
- (BOOL)hasArrayForKey:(id)key;

- (NSArray<id> *)allKeys;
- (NSArray<id> *)allObjects;

@end

NS_ASSUME_NONNULL_END
