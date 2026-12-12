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

#import "DECompositionChange.h"

NS_ASSUME_NONNULL_BEGIN

@implementation DECompositionChange

- (instancetype)initWithFromRevision:(uint64_t)fromRevision
                          toRevision:(uint64_t)toRevision
                   compositionBefore:(DEComposition *)compositionBefore
                  compositionChanged:(BOOL)compositionChanged
                    portValuesBefore:(NSDictionary<NSNumber *, DEValue *> *)portValuesBefore
             portsWithoutValueBefore:(NSSet<NSNumber *> *)portsWithoutValueBefore
{
  self = [super init];
  if (self) {
    _fromRevision = fromRevision;
    _toRevision = toRevision;
    _compositionBefore = compositionBefore;
    _compositionChanged = compositionChanged;
    _portValuesBefore = [portValuesBefore copy];
    _portsWithoutValueBefore = [portsWithoutValueBefore copy];
  }
  return self;
}

- (NSSet<NSNumber *> *)changedPortIDs
{
  return [_portsWithoutValueBefore setByAddingObjectsFromArray:_portValuesBefore.allKeys];
}

- (NSString *)description
{
  return [NSString stringWithFormat:@"<%@: %p; revisions: %llu -> %llu; compositionChanged: %d; changedPortIDs: %@>",
                                    self.class,
                                    self,
                                    _fromRevision,
                                    _toRevision,
                                    _compositionChanged,
                                    self.changedPortIDs];
}

@end

NS_ASSUME_NONNULL_END
