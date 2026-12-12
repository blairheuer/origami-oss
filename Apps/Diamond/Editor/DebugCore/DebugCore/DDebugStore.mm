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

#import "DDebugStore.h"

@implementation DDebugStore {
  NSMapTable *_backingStore;
  NSMapTable *_arrayStore;
}

- (instancetype)init
{
  return nil;
}

- (id)objectForKeyedSubscript:(id)key
{
  // Check for an array first and use that
  if (NSHashTable<id> *table = [_arrayStore objectForKey:key]) {
    return table.allObjects;
  }
  return [_backingStore objectForKey:key];
}

- (BOOL)hasArrayForKey:(id)key
{
  return [_arrayStore objectForKey:key] != nil;
}

- (void)setObject:(id)obj forKeyedSubscript:(id)key
{
  // Clean up arrays if using this method
  if ([self hasArrayForKey:key]) {
    [_arrayStore removeObjectForKey:key];
  }

  [_backingStore setObject:obj forKey:key];
}

- (void)addObjectToArray:(id)obj forKey:(id)key
{
  NSHashTable<id> *table = [_arrayStore objectForKey:key];
  if (!table) {
    table = [NSHashTable weakObjectsHashTable];
    [_arrayStore setObject:table forKey:key];
  }
  [table addObject:obj];
}

- (NSArray<id> *)allKeys
{
  return _backingStore.dictionaryRepresentation.allKeys;
}

- (NSArray<id> *)allObjects
{
  return _backingStore.dictionaryRepresentation.allValues;
}

@end
