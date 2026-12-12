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

#import "NSSet+DAdditions.h"

NS_ASSUME_NONNULL_BEGIN

@implementation NSSet (DEAdditions)

- (NSSet *)map:(id _Nullable(NS_NOESCAPE ^)(id obj))mapFn
{
  NSMutableSet *results = [[NSMutableSet alloc] initWithCapacity:self.count];
  for (id obj in self) {
    id result = mapFn(obj);
    if (result) {
      [results addObject:result];
    }
  }
  return [results copy];
}

- (NSSet *)filter:(BOOL(NS_NOESCAPE ^)(id obj))filterFn
{
  NSMutableSet *results = [[NSMutableSet alloc] initWithCapacity:self.count];
  for (id obj in self) {
    if (filterFn(obj)) {
      [results addObject:obj];
    }
  }
  return [results copy];
}

- (BOOL)any:(BOOL(NS_NOESCAPE ^)(id obj))anyFn
{
  for (id obj in self) {
    if (anyFn(obj)) {
      return YES;
    }
  }
  return NO;
}

@end

NS_ASSUME_NONNULL_END
