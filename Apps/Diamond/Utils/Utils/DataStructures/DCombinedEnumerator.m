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

#import "DCombinedEnumerator.h"

#import <DEReportObjC/DEReportObjC.h>

static unsigned long kDisabledMutationsPtr;

@implementation DCombinedEnumerator {
  NSMutableArray<id<NSFastEnumeration>> *_enumerators;
  BOOL _wasUsedBefore; // Just to make sure it isn't accidentally used twice
}

+ (instancetype)combineEnumerators:(id<NSFastEnumeration>)firstEnumerator, ...
{
  DCombinedEnumerator *combined = [DCombinedEnumerator new];
  if (combined) {
    combined->_enumerators = [NSMutableArray array];

    va_list args;
    va_start(args, firstEnumerator);
    for (id<NSFastEnumeration> arg = firstEnumerator; arg != nil; arg = va_arg(args, id<NSFastEnumeration>)) {
      [combined->_enumerators addObject:arg];
    }
    va_end(args);
  }
  return combined;
}

- (NSUInteger)countByEnumeratingWithState:(NSFastEnumerationState *)state
                                  objects:(id __unsafe_unretained _Nullable[_Nonnull])buffer
                                    count:(NSUInteger)len
{
  while (_enumerators.count > 0) {
    id<NSFastEnumeration> currentEnumerator = [_enumerators firstObject];

    NSUInteger innerEnumeratorCount = [currentEnumerator countByEnumeratingWithState:state objects:buffer count:len];

    // mutationsPtr is a runtime check to help find cases when the enumerated object is illegally changed during enumeration.
    // This blog post explains how the Fast Enumeration generated code checks it on each iteration.
    // https://www.mikeash.com/pyblog/friday-qa-2010-04-16-implementing-fast-enumeration.html
    // The runtime check doesn't work with DCombinedEnumerator because each inner enumerator has a different mutationsPtr and
    // that makes it look like a mutation happened even when no mutation happened. We have to disable this check.
    // ***It is still illegal/undefined to mutate an array during enumeration!*** We just disable the preemptive crash for violators.
    state->mutationsPtr = &kDisabledMutationsPtr;

    if (innerEnumeratorCount > 0) {
      return innerEnumeratorCount;
    } else {
      [_enumerators removeObjectAtIndex:0]; // Remove the empty enumerator.

      // Reset the state
      state->state = 0;
      memset(state->extra, 0, sizeof(state->extra));

      continue; // Go through the loop again to look at the next enumerator
    }
  }

  // No more objects left
  if (_wasUsedBefore) {
    DEReportMustFix(
      @"An enumerator was saved and used in two for loops. That isn't allowed! Enumerators are single-use objects.");
  }
  _wasUsedBefore = YES;
  return 0;
}

@end
