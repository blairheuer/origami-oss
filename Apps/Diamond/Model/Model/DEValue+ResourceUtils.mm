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

#import "DEValue+ResourceUtils.h"

#import <EngineTypeAdapter/DResourceReference.h>
#import <Utils/DESafeAccess.h>

@implementation DEValue (ResourceUtils)

static void _findResourcesInUnstructured(id unstructured, NSMutableSet<NSNumber *> *const resourceIDs)
{
  // NOTE: All unhandled types do not require recursion and could not be resources.
  // NSNumber is only possibly considered a resource at the root which is handled before calling this.
  if (JSONObj *const asDictionary = DESafeDictionary(unstructured)) {
    // Recurse on dictionaries
    [asDictionary enumerateKeysAndObjectsUsingBlock:^(NSString *_Nonnull key, id _Nonnull obj, BOOL *_Nonnull stop) {
      _findResourcesInUnstructured(obj, resourceIDs);
    }];
  } else if (JSONArr *const asArray = DESafeArray(unstructured)) {
    // Recurse on arrays
    [asArray enumerateObjectsUsingBlock:^(id _Nonnull obj, NSUInteger idx, BOOL *_Nonnull stop) {
      _findResourcesInUnstructured(obj, resourceIDs);
    }];
  } else if (DResourceReference *const asResourceReference = DESafeCastToClass(unstructured, DResourceReference)) {
    // Resource references are definitely resources, so add them.
    [resourceIDs addObject:@(asResourceReference.identifier)];
  }
}

- (NSSet<NSNumber *> *)possibleResourceIDs
{
  NSMutableSet<NSNumber *> *resourceIDs = [NSMutableSet new];
  if (const DEIdentifier resourceID = self.opaqueValue) {
    // If this returns an identifier, then that is all it can be, so add and return it.
    [resourceIDs addObject:@(resourceID)];
  } else if (self.type == DEValueType::UNSTRUCTURED) {
    // If unstructured, then could contain nested values, so recurse and find them.
    _findResourcesInUnstructured(self.unstructured, resourceIDs);
  }
  return [resourceIDs copy];
}

@end
