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

#import "NSArray+DESelection.h"

#import <Utils/NSArray+DAdditions.h>

NS_ASSUME_NONNULL_BEGIN

@implementation NSArray (DESelection)

- (NSArray<id> *)de_modifiedContiguousSelectionBySelecting:(nullable id)selectedObject
                                         afterOldSelection:(NSArray<id> *)oldSelection
                                         withModifierFlags:(NSEventModifierFlags)modifierFlags
{
  NSArray<id> *newSelection;

  BOOL shiftDown = (modifierFlags & NSEventModifierFlagShift) != 0;
  BOOL commandDown = (modifierFlags & NSEventModifierFlagCommand) != 0;
  BOOL selectedNothing = selectedObject == nil;

  // Determine the range of identifiers that should be included in the shift range, if shift is down.
  NSArray<id> *shiftRange;
  if (shiftDown) {
    shiftRange = [self _de_shiftRangeAfterSelecting:selectedObject afterOldSelection:oldSelection];
    // If we didn't get a valid shift range then just append the new selection
    if (!shiftRange && selectedObject) {
      shiftRange = [oldSelection arrayByAddingObject:selectedObject];
    }
  }

  BOOL wasSelected = [oldSelection containsObject:selectedObject];
  if (commandDown || shiftDown) {
    if (selectedNothing) {
      // If you selected nothing, but had a modifier down, we won't change the selection.
      newSelection = oldSelection;
    } else if ((!commandDown && shiftDown)) {
      // If shift is down, but not command, then we want to make the selection the shift range.{
      newSelection = shiftRange;
    } else if ((commandDown && shiftDown)) {
      // If both shift and command are down, then we want to add the shift range to the selection.
      newSelection = [[oldSelection filter:^BOOL(id obj) {
        return ![shiftRange containsObject:obj];
      }] arrayByAddingObjectsFromArray:shiftRange];
    } else if (!wasSelected) {
      // Not currently selected, so add it
      newSelection = [oldSelection arrayByAddingObject:selectedObject];
    } else {
      // Remove from our selection
      newSelection = [oldSelection filter:^BOOL(id candidateObject) {
        return ![candidateObject isEqual:selectedObject];
      }];
    }
  } else if (selectedNothing) {
    // If no modifiers down and we selected nothing, then the selection should be cleared.
    newSelection = @[];
  } else {
    newSelection = @[ selectedObject ];
  }
  return newSelection;
}

- (NSArray<id> *)de_modifiedUnorderedSelectionBySelecting:(id)selectedObject
                                        afterOldSelection:(NSArray<id> *)oldSelection
                                        overrideSelection:(BOOL)overrideSelection
                                        withModifierFlags:(NSEventModifierFlags)modifierFlags
                                            ignoreCommand:(BOOL)ignoreCommand
{
  BOOL selectedNothing = selectedObject == nil;
  BOOL shiftDown = (modifierFlags & NSEventModifierFlagShift) != 0;
  BOOL commandDown = (modifierFlags & NSEventModifierFlagCommand) != 0;
  if (ignoreCommand) {
    commandDown = NO;
  }

  BOOL wasSelected = [oldSelection containsObject:selectedObject];
  NSArray<id> *newSelection;

  if (shiftDown || commandDown) {
    // If shift or command is down, add/remove to the selection.
    if (!wasSelected) {
      // If hit patch is not yet selected, add it to the selection.
      newSelection = [oldSelection arrayByAddingObject:selectedObject];
    } else {
      // If the patch is already selected, deselect it
      newSelection = [oldSelection filter:^BOOL(id candidateObject) {
        return ![candidateObject isEqual:selectedObject];
      }];
    }
  } else if (selectedNothing) {
    // If no modifiers down and we selected nothing, then the selection should be cleared.
    newSelection = @[];
  } else if (overrideSelection || !wasSelected) {
    if (selectedObject) {
      newSelection = @[ selectedObject ];
    } else {
      newSelection = @[];
    }
  } else {
    newSelection = oldSelection;
  }

  return newSelection;
}

- (NSArray *)_de_shiftRangeAfterSelecting:(id)currentSelectedObject afterOldSelection:(NSArray *)oldSelection
{
  NSArray *shiftRange = [NSArray new];
  id previousSelectedObject = oldSelection.lastObject;
  if (previousSelectedObject == nil || previousSelectedObject == currentSelectedObject) {
    // No selection or shift selecting to same layer should result in just the new identifier.
    shiftRange = @[ currentSelectedObject ];
  } else {
    // If we have any patches in our selection that aren't layers we should keep them selected
    NSMutableArray *selection = [oldSelection mutableCopy];
    // Only layers should be in our array
    [selection removeObjectsInArray:self];
    NSMutableArray *mutableShiftRange = selection;
    __block NSUInteger lastSelectionIndex = NSNotFound;
    __block NSUInteger currentSelectionIndex = NSNotFound;
    __block BOOL include = NO;
    [self enumerateObjectsUsingBlock:^(id currentObject, NSUInteger idx, BOOL *stop) {
      if ([currentObject isEqual:previousSelectedObject]) {
        lastSelectionIndex = idx;
        [mutableShiftRange addObject:currentObject];
        include = !include; // start or stop including the selection
      } else if ([currentObject isEqual:currentSelectedObject]) {
        currentSelectionIndex = idx;
        [mutableShiftRange addObject:currentObject];
        include = !include; // start or stop including the selection
      } else if (include) {
        [mutableShiftRange addObject:currentObject];
      }
    }];

    // If we found both layers, then use the layers we found as the range to select.
    if (lastSelectionIndex != NSNotFound && currentSelectionIndex != NSNotFound) {
      shiftRange = [mutableShiftRange copy];
      if (lastSelectionIndex < currentSelectionIndex) {
        // Keep the last identifier at the end, so that subsequent range selections are from that layer.
        shiftRange = [shiftRange.reverseObjectEnumerator allObjects];
      }
    }
  }
  return shiftRange;
}

- (NSArray<id> *)de_modifiedSelectionWithInitialSelection:(NSArray<id> *)initialSelection
                                          commandDragging:(BOOL)commandDragging
                                            shiftDragging:(BOOL)shiftDragging
{
  if (!commandDragging && !shiftDragging) {
    return self;
  }

  NSMutableArray<id> *mutableSelection = [initialSelection mutableCopy];
  for (id selectedItem in self) {
    BOOL selected = [initialSelection containsObject:selectedItem];
    if (shiftDragging) {
      // Shift drag, so toggle selection.
      if (selected) {
        [mutableSelection removeObject:selectedItem];
      } else {
        [mutableSelection addObject:selectedItem];
      }
    } else if (commandDragging) {
      // Command drag, so remove from selection if selected.
      if (selected) {
        [mutableSelection removeObject:selectedItem];
      }
    } else {
      // Normal drag, so add to selection if not already selected.
      if (!selected) {
        [mutableSelection addObject:selectedItem];
      }
    }
  }
  return mutableSelection.copy;
}

@end

NS_ASSUME_NONNULL_END
