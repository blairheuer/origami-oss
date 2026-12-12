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

#import "DEDiffResult.h"

#import <Model/DEIdentifiable.h>
#import <folly/container/F14Map.h>
#import <folly/container/F14Set.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DEDiffResult

- (instancetype)initWithAdded:(NSSet<id> *)added changed:(NSArray<id> *)changed deleted:(NSSet<id> *)deleted
{
  self = [super init];
  if (!self) {
    return nil;
  }

  _added = added.count ? added : [NSSet set];
  _changed = changed.count ? changed : @[];
  _deleted = deleted.count ? deleted : [NSSet set];

  return self;
}

+ (instancetype)diffResultForNonIdentifiableObjects:(NSArray<id> *)oldObjects newObjects:(NSArray<id> *)newObjects
{
  if (oldObjects == newObjects) {
    return [[DEDiffResult alloc] initWithAdded:[NSSet set] changed:@[] deleted:[NSSet set]];
  }

  NSSet<id> *newSet = [NSSet setWithArray:newObjects];
  NSSet<id> *oldSet = [NSSet setWithArray:oldObjects];

  NSMutableSet<id> *deletedSet = [NSMutableSet set];
  for (id oldObject in oldObjects) {
    if (![newSet containsObject:oldObject]) {
      [deletedSet addObject:oldObject];
    }
  }

  NSMutableSet<id> *addedSet = [NSMutableSet set];
  for (id newObject in newObjects) {
    if (![oldSet containsObject:newObject]) {
      [addedSet addObject:newObject];
    }
  }

  return [[DEDiffResult alloc] initWithAdded:addedSet changed:@[] deleted:deletedSet];
}

+ (instancetype)diffResultForIdentifiableObjects:(NSArray<id<DEIdentifiable>> *)oldObjects
                                      newObjects:(NSArray<id<DEIdentifiable>> *)newObjects
                              changedObjectBlock:(id _Nullable (^)(id, id))changedObjectBlock
{
  if (oldObjects == newObjects) {
    // Early return if these two arrays are exactly the same by pointer equality
    return [[DEDiffResult alloc] initWithAdded:[NSSet set] changed:@[] deleted:[NSSet set]];
  }

  NSMutableSet<id> *addedSet = [NSMutableSet set];

  // TODO: Use the existing lookup map instead of making our own
  folly::F14FastMap<DEIdentifier, id<DEIdentifiable>> newObjectsByID(newObjects.count);
  folly::F14FastSet<DEIdentifier> oldIDs(oldObjects.count);
  for (id<DEIdentifiable> newObject in newObjects) {
    DEIdentifier identifier = newObject.identifier;
    if (newObjectsByID.find(identifier) == newObjectsByID.end()) {
      newObjectsByID[identifier] = newObject;
    } else {
      [addedSet addObject:newObject];
    }
  }

  NSMutableArray<id> *changedModels = [NSMutableArray array];

  NSMutableSet<id> *deletedSet = [NSMutableSet set];
  for (id<DEIdentifiable> oldObject in oldObjects) {
    DEIdentifier identifier = oldObject.identifier;
    oldIDs.emplace(identifier);

    const auto &newObjFoundIt = newObjectsByID.find(identifier);
    if (newObjFoundIt == newObjectsByID.end()) {
      // New model not found
      [deletedSet addObject:oldObject];
    } else {
      id<DEIdentifiable> newObject = newObjFoundIt->second;
      if (id diff = changedObjectBlock(oldObject, newObject)) {
        [changedModels addObject:diff];
      }
    }
  }

  // We can only loop through the enumerators once each. If that becomes a burden we can instead have a block
  // which returns an enumerator. For now, it is fine because we can loop over the map with all values
  for (const auto &it : newObjectsByID) {
    if (oldIDs.find(it.first) == oldIDs.end()) {
      [addedSet addObject:it.second];
    }
  }

  return [[DEDiffResult alloc] initWithAdded:[addedSet copy] changed:[changedModels copy] deleted:[deletedSet copy]];
}

@end

NS_ASSUME_NONNULL_END
