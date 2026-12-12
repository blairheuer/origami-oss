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

#import "DEConnectionModel+Utils.h"

@implementation DEConnectionModel (Utils)

+ (instancetype)modelWithFromPortIdentifier:(DEIdentifier)fromPort
                          ofPatchIdentifier:(DEIdentifier)fromPatch
                           toPortIdentifier:(DEIdentifier)toPort
                          ofPatchIdentifier:(DEIdentifier)toPatch
{
  return [[self alloc] initWithFromPort:fromPort fromPatch:fromPatch toPort:toPort toPatch:toPatch];
}

+ (DEIdentifier)draggingLocationIdentifier
{
  static DEIdentifier draggingLocationIdentifier;
  if (draggingLocationIdentifier == 0) {
    draggingLocationIdentifier = DEIdentifierCreate();
  }
  return draggingLocationIdentifier;
}

+ (NSSet<NSNumber *> *)connectedPortsToPatchWithId:(DEIdentifier)patchId
                                       connections:(NSArray<DEConnectionModel *> *)connections
{
  NSMutableSet<NSNumber *> *set = [NSMutableSet new];
  for (const DEConnectionModel *c in connections) {
    if (c.fromPatch == patchId) {
      [set addObject:@(c.fromPort)];
    }
    if (c.toPatch == patchId) {
      [set addObject:@(c.toPort)];
    }
  }

  return set.copy;
}

@end
