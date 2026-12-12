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

#import "NSArray+DAdditions.h"

#import "NSDictionary+DAdditions.h"

@implementation NSArray (DEAdditions)

- (id)de_firstObjectPassingTest:(BOOL(NS_NOESCAPE ^)(id obj, NSUInteger idx, BOOL *stop))test
{
  NSUInteger idx = [self indexOfObjectPassingTest:test];
  return idx != NSNotFound ? self[idx] : nil;
}

- (id)firstObjectPassingTest:(BOOL(NS_NOESCAPE ^)(id obj, NSUInteger idx, BOOL *stop))test
            relativeToObject:(id)relativeToObject
                 inDirection:(BOOL)isForward
                    wrapping:(BOOL)wrapping
{
  if (!relativeToObject) {
    return nil;
  }

  NSArray *objects = isForward ? self : [[self reverseObjectEnumerator] allObjects];
  NSInteger idx = [objects indexOfObject:relativeToObject];

  if (idx == NSNotFound) {
    return nil;
  }

  id result =
    [[objects subarrayWithRange:NSMakeRange(idx + 1, objects.count - idx - 1)] de_firstObjectPassingTest:test];
  if (!result && wrapping) {
    result = [[objects subarrayWithRange:NSMakeRange(0, idx + 1)] de_firstObjectPassingTest:test];
  }

  return result;
}

- (NSArray *)objectsPassingTest:(BOOL(NS_NOESCAPE ^)(id obj, NSUInteger idx, BOOL *stop))test
{
  // Can we make this more efficient by tracking indices?
  NSMutableArray *mutableArray = [NSMutableArray array];
  [self enumerateObjectsUsingBlock:^(id obj, NSUInteger idx, BOOL *stop) {
    if (test(obj, idx, stop)) {
      [mutableArray addObject:obj];
    }
  }];
  return [mutableArray copy];
}

- (BOOL)isEqualToArray:(NSArray *)otherArray withComparator:(BOOL(NS_NOESCAPE ^)(id a, id b))compare
{
  if (self.count != otherArray.count) {
    return NO;
  }
  NSEnumerator *ae = self.objectEnumerator;
  NSEnumerator *ab = otherArray.objectEnumerator;
  id oa;
  id ob;
  while ((oa = ae.nextObject) && (ob = ab.nextObject)) {
    if (!compare(oa, ob)) {
      return NO;
    }
  }
  return YES;
}

- (NSArray *)mapObjects:(id(NS_NOESCAPE ^)(id obj, NSUInteger idx, BOOL *stop))mapFn
{
  NSMutableArray *mutableArray = [NSMutableArray arrayWithCapacity:self.count];
  [self enumerateObjectsWithOptions:0
                         usingBlock:^(id obj, NSUInteger idx, BOOL *stop) {
                           id newObject = mapFn(obj, idx, stop);
                           if (newObject) {
                             [mutableArray addObject:newObject];
                           }
                         }];
  return [mutableArray copy];
}

- (NSSet *)mapToSet:(id(NS_NOESCAPE ^)(id obj))mapFn
{
  NSMutableSet *mutableSet = [NSMutableSet set];
  [self enumerateObjectsUsingBlock:^(id obj, NSUInteger idx, BOOL *stop) {
    id newObject = mapFn(obj);
    if (newObject) {
      [mutableSet addObject:newObject];
    }
  }];
  return [mutableSet copy];
}

- (NSArray *)map:(id _Nullable(NS_NOESCAPE ^)(id obj))mapFn
{
  NSMutableArray *mutableArray = [NSMutableArray arrayWithCapacity:self.count];
  for (id obj in self) {
    id newObject = mapFn(obj);
    if (newObject) {
      [mutableArray addObject:newObject];
    }
  }
  return [mutableArray copy];
}

- (NSArray *)reverseMap:(id(NS_NOESCAPE ^)(id obj))mapFn
{
  NSMutableArray *mutableArray = [NSMutableArray arrayWithCapacity:self.count];
  for (id obj in self.reverseObjectEnumerator) {
    id newObject = mapFn(obj);
    if (newObject) {
      [mutableArray addObject:newObject];
    }
  }
  return [mutableArray copy];
}

- (void)enumeratePairs:(void(NS_NOESCAPE ^)(id first, id second, BOOL *stop))enumerateBlock
{
  BOOL stopBool = false;

  id previousObject = nil;
  for (id object in self) {
    if (previousObject) {
      enumerateBlock(previousObject, object, &stopBool);
      if (stopBool) {
        break;
      }
    }
    previousObject = object;
  }
}

- (NSArray *)filter:(BOOL(NS_NOESCAPE ^)(id obj))mapFn
{
  NSIndexSet *idxs = [self indexesOfObjectsPassingTest:^BOOL(id obj, NSUInteger idx, BOOL *stop) {
    return mapFn(obj);
  }];
  return [self objectsAtIndexes:idxs];
}

- (id)reduce:(id(NS_NOESCAPE ^)(id prev, id current, NSUInteger idx))reduceFunction
{
  return [self reduce:reduceFunction withInitial:nil];
}

- (id)reduce:(id(NS_NOESCAPE ^)(id prev, id current, NSUInteger idx))reduceFunction withInitial:(id)initial
{
  __block id prev = initial;
  [self enumerateObjectsUsingBlock:^(id obj, NSUInteger idx, BOOL *stop) {
    prev = reduceFunction(prev, obj, idx);
  }];
  return prev;
}

- (NSDictionary *)groupBy:(id(NS_NOESCAPE ^)(id obj))keyFn
{
  NSMutableDictionary *byKey = [NSMutableDictionary dictionary];

  [self enumerateObjectsUsingBlock:^(id obj, NSUInteger idx, BOOL *stop) {
    id key = keyFn(obj);
    if (!key) {
      key = [NSNull null];
    }

    NSMutableArray *a = byKey[key];
    if (!a) {
      a = [NSMutableArray array];
      byKey[key] = a;
    }

    [a addObject:obj];
  }];

  return [byKey mapObjects:^id(id key, id obj, BOOL *stop) {
    return [obj copy];
  }];
}

- (NSDictionary *)indexBy:(id<NSCopying>(NS_NOESCAPE ^)(id obj))indexFn
{
  NSMutableDictionary *byKey = [NSMutableDictionary dictionary];
  [self enumerateObjectsUsingBlock:^(id obj, NSUInteger idx, BOOL *stop) {
    id<NSCopying> index = indexFn(obj);
    if (index != nil) {
      byKey[indexFn(obj)] = obj;
    }
  }];
  return [byKey copy];
}

- (BOOL)all:(BOOL(NS_NOESCAPE ^)(id obj))allFn
{
  for (id entry in self) {
    if (allFn(entry) == NO) {
      return NO;
    }
  }
  return YES;
}

- (BOOL)any:(BOOL(NS_NOESCAPE ^)(id obj))anyFn
{
  for (id entry in self) {
    if (anyFn(entry) == YES) {
      return YES;
    }
  }
  return NO;
}

- (NSUInteger)de_countObjectsPassingTest:(BOOL(NS_NOESCAPE ^)(id obj))test
{
  NSUInteger count = 0;
  for (id obj in self) {
    if (test(obj)) {
      count++;
    }
  }
  return count;
}

@end
