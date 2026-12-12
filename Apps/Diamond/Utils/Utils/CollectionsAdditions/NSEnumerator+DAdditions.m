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

#import "NSEnumerator+DAdditions.h"

@implementation NSEnumerator (DEAdditions)

- (id)de_firstObjectPassingTest:(BOOL(NS_NOESCAPE ^)(id obj))test
{
  for (id obj in self) {
    if (test(obj)) {
      return obj;
    }
  }
  return nil;
}

- (BOOL)all:(BOOL(NS_NOESCAPE ^)(id obj))test
{
  for (id obj in self) {
    if (!test(obj)) {
      return NO;
    }
  }
  return YES;
}

- (BOOL)any:(BOOL(NS_NOESCAPE ^)(id obj))test
{
  for (id obj in self) {
    if (test(obj)) {
      return YES;
    }
  }
  return NO;
}

- (NSUInteger)countObjectsPassingTest:(BOOL(NS_NOESCAPE ^)(id obj))test
{
  NSUInteger count = 0;
  for (id obj in self) {
    if (test(obj)) {
      count++;
    }
  }
  return count;
}

- (NSArray *)filter:(BOOL(NS_NOESCAPE ^)(id obj))test
{
  NSMutableArray *result = [NSMutableArray array];
  for (id obj in self) {
    if (test(obj)) {
      [result addObject:obj];
    }
  }
  return [result copy];
}

@end
