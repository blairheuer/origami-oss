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

#import "DEPatchModel+Enumerate.h"

NS_ASSUME_NONNULL_BEGIN

@interface DEPatchModelEnumerator : NSEnumerator

@end

@implementation DEPatchModelEnumerator {
  NSMutableArray<NSEnumerator<DEPatchModel *> *> *_enumerators;
}

- (instancetype)initWithPatchModel:(DEPatchModel *)patchModel
{
  self = [super init];
  if (self) {
    NSEnumerator<DEPatchModel *> *firstEnumerator = @[ patchModel ].objectEnumerator;
    _enumerators = [NSMutableArray arrayWithObject:firstEnumerator];
  }
  return self;
}

- (nullable DEPatchModel *)nextObject
{
  while (_enumerators.count > 0) {
    NSEnumerator<DEPatchModel *> *currentEnumerator = [_enumerators firstObject];
    DEPatchModel *obj = [currentEnumerator nextObject];
    if (obj) {
      if (obj.subpatches.count > 0) {
        [_enumerators addObject:obj.subpatches.objectEnumerator];
      }
      return obj;
    } else {
      [_enumerators removeObjectAtIndex:0]; // Remove the empty enumerator.
      continue; // Go through the loop again to look at the next enumerator
    }
  }
  return nil;
}

@end

@implementation DEPatchModel (Enumerate)

- (id<NSFastEnumeration>)recursivePatchEnumerator_DO_NOT_USE
{
  if (self.subpatches.count == 0) {
    // Avoid allocating the whole recursive enumerator for the case that we don't have any children
    return @[ self ];
  }

  return [[DEPatchModelEnumerator alloc] initWithPatchModel:self];
}

@end

@implementation DEPatchContainer (Enumerate)

- (id<NSFastEnumeration>)recursivePatchEnumerator
{
  if (self.subpatches.count == 0) {
    // Avoid allocating the whole recursive enumerator for the case that we don't have any children
    return @[ self ];
  }

  return [[DEPatchModelEnumerator alloc] initWithPatchModel:self];
}

@end

NS_ASSUME_NONNULL_END
