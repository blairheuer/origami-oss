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

#import "DTemporaryCombinedDictionary.h"

@interface DCombinedKeyEnumerator : NSEnumerator
@end

@implementation DCombinedKeyEnumerator {
  NSEnumerator *_first;
  NSEnumerator *_second;
}

- (instancetype)initWithFirst:(NSEnumerator *)first second:(NSEnumerator *)second
{
  self = [super init];
  if (self) {
    _first = first;
    _second = second;
  }
  return self;
}

- (id)nextObject
{
  while (_first || _second) {
    id toReturn = [_first nextObject];
    if (toReturn) {
      return toReturn;
    }
    // The first enumerator is empty. Put the second enumerator in the first position.
    // If this has already run then they'll both end up nil
    _first = _second;
    _second = nil;
  }
  return nil;
}

@end

@implementation DTemporaryCombinedDictionary {
  NSDictionary *_first;
  NSDictionary *_second;
}

+ (instancetype)combineFirstDictionary:(NSDictionary *)firstDictionary secondDictionary:(NSDictionary *)secondDictionary
{
  DTemporaryCombinedDictionary *combined = [DTemporaryCombinedDictionary new];
  combined->_first = [firstDictionary copy];
  combined->_second = [secondDictionary copy];
  return combined;
}

- (NSUInteger)count
{
  return _first.count + _second.count;
}

- (nullable id)objectForKey:(id)aKey
{
  return _first[aKey] ?: _second[aKey];
}

- (NSEnumerator *)keyEnumerator
{
  return [[DCombinedKeyEnumerator alloc] initWithFirst:_first.keyEnumerator second:_second.keyEnumerator];
}

- (instancetype)copyWithZone:(NSZone *)zone
{
  // We are immutable, so we can return self
  return self;
}

@end
