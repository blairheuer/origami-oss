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

#import "NSDictionary+DAdditions.h"

@implementation NSDictionary (DEAdditions)

- (NSDictionary *)mapObjects:(id (^)(id key, id obj, BOOL *stop))mapFn
{
  NSMutableDictionary *mutableDict = [[NSMutableDictionary alloc] initWithCapacity:self.count];
  [self enumerateKeysAndObjectsUsingBlock:^(id key, id obj, BOOL *stop) {
    id mapped = mapFn(key, obj, stop);
    if (mapped) {
      mutableDict[key] = mapped;
    }
  }];
  return [mutableDict copy];
}

- (NSDictionary *)mapKeys:(id (^)(id key, id obj, BOOL *stop))mapFn
{
  NSMutableDictionary *mutableDict = [[NSMutableDictionary alloc] initWithCapacity:self.count];
  [self enumerateKeysAndObjectsUsingBlock:^(id key, id obj, BOOL *stop) {
    id mappedKey = mapFn(key, obj, stop);
    if (mappedKey) {
      mutableDict[mappedKey] = obj;
    }
  }];
  return [mutableDict copy];
}

- (NSDictionary *)dictionaryByAddingDictionary:(NSDictionary *)dict
{
  NSMutableDictionary *md = [self mutableCopy];
  [md addEntriesFromDictionary:dict];
  return [md copy];
}

- (NSDictionary *)dictionaryByRemovingObjectForKey:(id)key
{
  NSMutableDictionary *md = [self mutableCopy];
  [md removeObjectForKey:key];
  return [md copy];
}

- (instancetype)dictionaryWithAllowedKeys:(NSArray<id> *)allowlist
{
  NSMutableDictionary *md = [self mutableCopy];
  return [md mapObjects:^id _Nullable(id _Nonnull key, id _Nonnull obj, BOOL *_Nonnull stop) {
    if ([allowlist containsObject:key]) {
      return obj;
    }
    return nil;
  }];
}

- (NSDictionary *)dictionaryBySettingObject:(id)object forKey:(id)key
{
  if (object && key) {
    NSMutableDictionary *md = [self mutableCopy];
    md[key] = object;
    return [md copy];
  }
  return self;
}

#pragma mark - Dependency Sort

- (void)_orderDictionaryKeysByDependenciesHelper:(id)item
                                         visited:(NSMutableSet<id> *)visited
                                           stack:(NSMutableArray<id> *)orderedItems
                                           block:(NSArray<id> * (^)(id))dependenciesBlock
{
  [visited addObject:item];

  NSArray<id> *deps = dependenciesBlock(self[item]);
  for (id dep in deps) {
    if (![visited containsObject:dep]) {
      [self _orderDictionaryKeysByDependenciesHelper:dep visited:visited stack:orderedItems block:dependenciesBlock];
    }
  }

  [orderedItems addObject:item];
}

// This method implements a topological sort over the graph
// formed by the keys in the dictionary as nodes
// and the adjacency list for each node provided by dependenciesBlock
- (NSArray<id> *)orderDictionaryKeysByDependencies:(NSArray<id> * (^)(id v))dependenciesBlock
{
  NSMutableArray<id> *orderedItems = [NSMutableArray arrayWithCapacity:self.count];
  NSMutableSet<id> *visited = [NSMutableSet set];

  NSArray<id> *allKeys = self.allKeys;
  for (NSString *item in allKeys) {
    if (![visited containsObject:item]) {
      [self _orderDictionaryKeysByDependenciesHelper:item visited:visited stack:orderedItems block:dependenciesBlock];
    }
  }

  return [orderedItems copy];
}

- (void)enumerateKeysAndObjects:(void (^)(id key, id obj, BOOL *stop))block
                 byDependencies:(NSArray<id> * (^)(id v))dependenciesBlock
{
  NSArray<id> *orderedKeys = [self orderDictionaryKeysByDependencies:dependenciesBlock];
  BOOL stop = NO;
  for (id k in orderedKeys) {
    block(k, self[k], &stop);
    if (stop) {
      break;
    }
  }
}

@end
