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

#import "DEReusePool.h"

#import <DEReportObjC/DEReportObjC.h>

typedef id (^DEReusePoolCreateBlock)(void);
typedef void (^DEReusePoolDequeueBlock)(id);
typedef void (^DEReusePoolRecycleBlock)(id);

@implementation DEReusePool {
  DEReusePoolCreateBlock _createBlock;
  DEReusePoolDequeueBlock _dequeueBlock;
  DEReusePoolRecycleBlock _recycleBlock;
  NSMutableSet<id> *_objectPool;
}

- (instancetype)initWithCreateBlock:(id (^)())createBlock
                       dequeueBlock:(nullable void (^)(id dequeuedObject))dequeueBlock
                       recycleBlock:(nullable void (^)(id recycledObject))recycleBlock
{
  if (!(self = [super init])) {
    return nil;
  }
  _objectPool = [NSMutableSet set];
  _createBlock = [createBlock copy];
  _dequeueBlock = [dequeueBlock copy];
  _recycleBlock = [recycleBlock copy];
  return self;
}

- (void)warmPoolWithCount:(NSUInteger)count
{
  for (NSUInteger i = 0; i < count; i++) {
    [_objectPool addObject:_createBlock()];
  }
}

- (id)dequeueObject
{
  if (_objectPool.count == 0) {
    // Create a few objects to seed the empty pool
    [self warmPoolWithCount:5];
  }
  id object = [_objectPool anyObject];
  if (!object) {
    DEReportMustFix(
      @"Got a nil object back from the pool. This shouldn't happen and is either a bug or a serious memory issue");
    return nil;
  }
  [_objectPool removeObject:object];
  if (_dequeueBlock) {
    _dequeueBlock(object);
  }
  return object;
}

- (void)recycleObject:(id)object
{
  if (_recycleBlock) {
    _recycleBlock(object);
  }
  [_objectPool addObject:object];
}

@end
