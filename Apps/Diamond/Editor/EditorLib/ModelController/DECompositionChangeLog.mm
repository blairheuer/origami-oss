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

#import "DECompositionChangeLog+Private.h"

NS_ASSUME_NONNULL_BEGIN

@implementation DECompositionChangeLog {
  NSUInteger _capacity;
  NSMutableArray<DECompositionChange *> *_changes;
}

- (instancetype)initWithCapacity:(NSUInteger)capacity
{
  self = [super init];
  if (self) {
    _capacity = capacity;
    _changes = [NSMutableArray arrayWithCapacity:capacity];
  }
  return self;
}

- (NSArray<DECompositionChange *> *)changes
{
  return [_changes copy];
}

- (void)recordChangeWithCompositionBefore:(DEComposition *)compositionBefore
                       compositionChanged:(BOOL)compositionChanged
                         portValuesBefore:(NSDictionary<NSNumber *, DEValue *> *)portValuesBefore
                  portsWithoutValueBefore:(NSSet<NSNumber *> *)portsWithoutValueBefore
{
  const uint64_t fromRevision = _revision;
  _revision++;

  auto *const change = [[DECompositionChange alloc] initWithFromRevision:fromRevision
                                                              toRevision:_revision
                                                       compositionBefore:compositionBefore
                                                      compositionChanged:compositionChanged
                                                        portValuesBefore:portValuesBefore
                                                 portsWithoutValueBefore:portsWithoutValueBefore];

  DECompositionChange *const previous = _changes.lastObject;
  if (previous && [self _canMergeChange:change intoChange:previous]) {
    _changes[_changes.count - 1] = [[DECompositionChange alloc] initWithFromRevision:previous.fromRevision
                                                                          toRevision:_revision
                                                                   compositionBefore:previous.compositionBefore
                                                                  compositionChanged:NO
                                                                    portValuesBefore:previous.portValuesBefore
                                                             portsWithoutValueBefore:previous.portsWithoutValueBefore];
    return;
  }

  [_changes addObject:change];
  if (_changes.count > _capacity) {
    [_changes removeObjectAtIndex:0];
  }
}

- (BOOL)_canMergeChange:(DECompositionChange *)change intoChange:(DECompositionChange *)previous
{
  if (change.compositionChanged || previous.compositionChanged) {
    return NO;
  }
  NSSet<NSNumber *> *const previousPortIDs = previous.changedPortIDs;
  return previousPortIDs.count == 1 && [previousPortIDs isEqualToSet:change.changedPortIDs];
}

- (BOOL)coversRevision:(uint64_t)revision
{
  if (revision > _revision) {
    return NO;
  }
  DECompositionChange *const oldest = _changes.firstObject;
  return oldest ? revision >= oldest.fromRevision : revision == _revision;
}

@end

NS_ASSUME_NONNULL_END
