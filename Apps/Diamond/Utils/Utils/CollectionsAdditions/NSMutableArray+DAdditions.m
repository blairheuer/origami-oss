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

#import "NSMutableArray+DAdditions.h"

#import <DEReportObjC/DEReportObjC.h>

@implementation NSMutableArray (DEAdditions)

- (void)moveObjectFromIndex:(NSUInteger)oldIndex toIndex:(NSUInteger)newIndex
{
  const BOOL outOfBounds = oldIndex >= [self count];
  DEReportMustFixIf(outOfBounds, @"Old index is out of bounds");
  if (newIndex != oldIndex && !outOfBounds) {
    id obj = [self objectAtIndex:oldIndex];
    [self removeObjectAtIndex:oldIndex];
    if (newIndex >= [self count]) {
      [self addObject:obj];
    } else {
      [self insertObject:obj atIndex:newIndex];
    }
  }
}

- (void)moveObjectsFromIndexSet:(NSIndexSet *)indexSet toAboveIndex:(NSUInteger)newIndex
{
  __block NSInteger targetIndex = newIndex;
  const NSUInteger count = [self count];
  // Calculate the new starting point index.
  [indexSet enumerateIndexesUsingBlock:^(NSUInteger idx, BOOL *_Nonnull stop) {
    if (idx > count) {
      DECReportMustFix(@"indexSet is out of bounds");
      return;
    }
    if (idx < newIndex && targetIndex > 0) {
      targetIndex--;
    }
  }];

  if (targetIndex + indexSet.count > [self count]) {
    DEReportMustFix(@"indexSet is out of bounds");
    return;
  }

  NSIndexSet *indices = [NSIndexSet indexSetWithIndexesInRange:NSMakeRange(targetIndex, indexSet.count)];

  NSArray<id> *objects = [self objectsAtIndexes:indexSet];
  [self removeObjectsAtIndexes:indexSet];
  [self insertObjects:objects atIndexes:indices];
}

@end
