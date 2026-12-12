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

#import "DECoalescedUndoInfo.h"

#import <map>

#import <Model/DEValue.h>

@implementation DECoalescedUndoInfo {
  std::multimap<DEIdentifier, NSUInteger> _registration;
}

- (instancetype)init
{
  self = [super init];
  if (self) {
    _portValuesToAdd = [NSMutableDictionary dictionary];
    _portValuesToRemove = [NSMutableSet set];
  }
  return self;
}

- (void)registerPortID:(DEIdentifier)portID component:(NSUInteger)component
{
  _registration.insert(std::make_pair(portID, component));
}

- (BOOL)hasRegisteredPortID:(DEIdentifier)portID component:(NSUInteger)component
{
  auto range = _registration.equal_range(portID);
  for (auto it = range.first; it != range.second; it++) {
    if (it->second == component) {
      return YES;
    }
  }
  return NO;
}

- (NSString *)description
{
  NSString *compositionDescription =
    self.composition ? [NSString stringWithFormat:@"Composition %p", self.composition] : @"No composition";
  return [NSString stringWithFormat:@"<%@ %p Port count %lu %@>",
                                    self.class,
                                    self,
                                    (self.portValuesToAdd.count + self.portValuesToRemove.count),
                                    compositionDescription];
}

@end
