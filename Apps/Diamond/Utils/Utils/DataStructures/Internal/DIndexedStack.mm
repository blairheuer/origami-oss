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

#import "DIndexedStack.h"

NS_ASSUME_NONNULL_BEGIN

@implementation DIndexedStack {
  NSIndexPath *_indexPath;
  NSCountedSet<id> *_set;
  NSMutableArray<id> *_array;
}

- (instancetype)init
{
  self = [super init];
  if (!self) {
    return nil;
  }

  _array = [NSMutableArray array];
  _set = [NSCountedSet new];

  return self;
}

- (BOOL)empty
{
  return (_array.count == 0);
}

- (void)push:(id)item withIndex:(NSUInteger)index
{
  if (_indexPath) {
    _indexPath = [_indexPath indexPathByAddingIndex:index];
  } else {
    _indexPath = [NSIndexPath indexPathWithIndex:index];
  }

  [_array addObject:item];
  [_set addObject:item];
}

- (nullable id)pop
{
  id item = nil;
  if (_array.count > 0) {
    item = [_array lastObject];
    [_set removeObject:item];
    [_array removeLastObject];
    _indexPath = [_indexPath indexPathByRemovingLastIndex];
  }
  return item;
}

- (NSIndexPath *)indexPath
{
  return [_indexPath copy];
}

- (BOOL)contains:(id)item
{
  return [_set containsObject:item];
}

@end

NS_ASSUME_NONNULL_END
