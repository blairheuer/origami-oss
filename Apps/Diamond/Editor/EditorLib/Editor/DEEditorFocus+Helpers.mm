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

#import "DEEditorFocus+Helpers.h"

#import <Model/NSNumber+DEIdentifier.h>

@implementation DEEditorFocus (Helpers)
- (DEIdentifier)selectedPatch
{
  return [self.selectedPatches.firstObject deIdentifierValue];
}

- (BOOL)containsPatch:(DEIdentifier)patch
{
  return [self.selectedPatches containsObject:@(patch)];
}

- (BOOL)containsAnyPatch:(NSArray<NSNumber *> *)patchesToCheckFor
{
  for (NSNumber *patchToCheckFor in patchesToCheckFor) {
    if ([self.selectedPatches containsObject:patchToCheckFor]) {
      return true;
    }
  }
  return false;
}

- (BOOL)patchSelected:(DEIdentifier)patch
{
  // NOTE: This was expanded to be true whenever the focus contained the patch, but
  // that caused the patch to show selected with a port was selected. So hacked it
  // to fail when there is also a port selected. Really this should go back to only
  // when the target is the patch, but something with shadow selection with layers
  // made this necessary.
  return self.selectedPort == DEIdentifierInvalid && [self containsPatch:patch];
}

- (BOOL)editingPatchTitle:(DEIdentifier)patch
{
  return self.target == DEEditorFocusTargetPatchTitle && [self containsPatch:patch];
}

@end
