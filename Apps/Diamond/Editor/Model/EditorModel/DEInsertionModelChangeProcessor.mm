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

#import "DEInsertionModelChangeProcessor.h"

#import <unordered_set>

#import <DEReportObjC/DEReportObjC.h>
#import <EditorModel/DEInsertionModel.h>
#import <EngineTypeAdapter/objc_collections_interop.h>
#import <Model/DEIdentifier.h>
#import <Model/DEInstanceDiff.h>
#import <Model/DELayerHierarchy.h>
#import <Model/DEPatchGraphDiff.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPatchModel+Enumerate.h>
#import <Model/DEPortModel.h>
#import <DiamondPreferences/DEPreferences.h>
#import <Utils/NSArray+DAdditions.h>
#import <folly/container/F14Set.h>

@implementation DEInsertionModelChangeProcessor {
  // Kept around so that we can compute what was removed next time.
  folly::F14FastSet<DEIdentifier> _previousPatchIDs;
  folly::F14FastSet<DEIdentifier> _previousPortIDs;
  DEPatchContainer *_previousRootPatch;
}

- (BOOL)processNextRootPatch:(DEPatchContainer *)rootPatch diff:(nullable DEPatchGraphDiff *)diff
{
  if (diff && diff.oldPatch.identifier == rootPatch.identifier) {
    return [self _processNextRootPatch:rootPatch withDiff:diff];
  } else {
    return [self _processNextRootPatchSlowerWithoutDiff:rootPatch];
  }
}

- (BOOL)_processNextRootPatch:(DEPatchContainer *)rootPatch withDiff:(DEPatchGraphDiff *)diff
{
  folly::F14FastSet<DEIdentifier> removedPortIDs;

  const auto isIdentifierUsed = [&self](DEIdentifier identifier) -> BOOL {
    return (BOOL)(_previousPatchIDs.find(identifier) != _previousPatchIDs.end() ||
                  _previousPortIDs.find(identifier) != _previousPortIDs.end());
  };

  const auto addPortIDs = [&self, &isIdentifierUsed, &removedPortIDs](NSArray<DEPortModel *> *ports) -> BOOL {
    for (DEPortModel *port in ports) {
      DEIdentifier portID = port.identifier;
      if (isIdentifierUsed(portID)) {
        DECReportMustFix(@"Port invalid with duplicate identifier on port: %llu.", portID);
        return NO;
      }
      _previousPortIDs.emplace(portID);
      removedPortIDs.erase(portID); // If we thought this was removed and it was re-added then we need to erase it
    }

    return YES;
  };

  const auto addPatchAndPortIDs = [&self, &isIdentifierUsed, &addPortIDs](DEPatchModel *patch) -> BOOL {
    const DEIdentifier patchID = patch.identifier;

    // If the identifier is already used, then we have a duplicate and are invalid.
    if (isIdentifierUsed(patchID)) {
      DECReportMustFix(@"Patch invalid with duplicate identifier on patch: %llu.", patchID);
      return NO;
    }

    // Mark the patch identifier as used.
    _previousPatchIDs.emplace(patchID);

    // Check inputs and outputs, bail if either invalid.
    if (!addPortIDs(patch.inputs)) {
      return NO;
    }
    if (!addPortIDs(patch.outputs)) {
      return NO;
    }
    return YES;
  };

  const auto removePatchAndPortIDs = [&self, &removedPortIDs](DEPatchModel *patch) -> void {
    const DEIdentifier patchID = patch.identifier;

    _previousPatchIDs.erase(patchID);

    for (DEPortModel *port in patch.inputs) {
      _previousPortIDs.erase(port.identifier);
      removedPortIDs.emplace(port.identifier);
    }
    for (DEPortModel *port in patch.outputs) {
      _previousPortIDs.erase(port.identifier);
      removedPortIDs.emplace(port.identifier);
    }
  };

  // Whether the insertion is valid, update when validating and check still valid before
  // doing any further validation.
  BOOL valid = YES;

  if (valid) {
    valid = [self _validateLayerCounts:diff];
  }

  // We will build up an array of all the patches with any port changes because we will use
  // this to later compute which ports were added/removed.
  NSMutableArray<DEPatchGraphDiff *> *patchesWithPortChanges = [NSMutableArray array];
  NSMutableArray<DEInstanceDiff *> *instanceDiffsWithPortChanges = [NSMutableArray array];

  // Iterate over all the changed subpatches.
  if (valid) {
    [diff
      iterateSelf:^(DEPatchGraphDiff *changed) {
        // Note that we just do an object pointer comparison on these arrays. Because we usually
        // re-use objects when creating new patch models this actually filters out a lot of
        // patches where just their children or editorData changed.
        BOOL inputsChanged = changed.oldPatch.inputs != changed.updatedPatch.inputs;
        BOOL outputsChanged = changed.oldPatch.outputs != changed.updatedPatch.outputs;
        if (inputsChanged || outputsChanged) {
          [patchesWithPortChanges addObject:changed];
        }
      }
      changedSubPatches:^(DEInstanceDiff *changed) {
        BOOL inputsChanged = changed.oldInstance.inputs != changed.updatedInstance.inputs;
        BOOL outputsChanged = changed.oldInstance.outputs != changed.updatedInstance.outputs;
        if (inputsChanged || outputsChanged) {
          [instanceDiffsWithPortChanges addObject:changed];
        }
      }];
  }

  // First, remove any IDs from patches which were deleted or changed
  if (valid) {
    valid = [diff iterateDeletedPatches:^(DEPatchInstance *deletedPatch) {
      removePatchAndPortIDs(deletedPatch);
      return YES;
    }];
  }
  if (valid) {
    for (DEPatchGraphDiff *changedPatch in patchesWithPortChanges) {
      removePatchAndPortIDs(changedPatch.oldPatch);
    }

    for (DEInstanceDiff *changedPatch in instanceDiffsWithPortChanges) {
      removePatchAndPortIDs(changedPatch.oldInstance);
    }
  }

  // Now, add back in the IDs from any patches which were added (or were changed, so their previous IDs were already removed)
  if (valid) {
    valid = [diff iterateInsertedPatches:^(DEPatchInstance *insertedPatch) {
      return addPatchAndPortIDs(insertedPatch);
    }];
  }
  if (valid) {
    for (DEPatchGraphDiff *changedPatch in patchesWithPortChanges) {
      if (!addPatchAndPortIDs(changedPatch.updatedPatch)) {
        valid = NO;
        break;
      }
    }

    for (DEInstanceDiff *changedPatch in instanceDiffsWithPortChanges) {
      if (!addPatchAndPortIDs(changedPatch.updatedInstance)) {
        valid = NO;
        break;
      }
    }
  }

  if (valid) {
    // Yay! Valid
    _previousRootPatch = rootPatch;

    // Compute array of removed port ids.
    _removedPortIDs = diamond::NSArrayWriter(removedPortIDs, [](DEIdentifier identifier) { return @(identifier); });
  } else {
    // We can't process this patch. This is a rare case. We need to make sure the ivars for our port and patch IDs
    // match the previous port model, so we do this slow-ish recovery.
    _previousPortIDs.clear();
    _previousPatchIDs.clear();

    for (DEPatchModel *patch in _previousRootPatch.recursivePatchEnumerator) {
      addPatchAndPortIDs(patch);
    }
  }

  return valid;
}

- (BOOL)_validateLayerCounts:(DEPatchGraphDiff *)diff
{
  if (diff.oldPatch.type != DEPatchTypeLayer && diff.updatedPatch.type != DEPatchTypeLayer &&
      diff.oldPatch.layerHierarchy == nil && diff.updatedPatch.layerHierarchy == nil) {
    // This is not a layer container, so there is nothing to check
    return YES;
  }

  // Track layer counts to confirm that change in layer count matches what we expect. Note that
  // we are only tracking before/after/delta on changed/inserted/deleted patches. Patches with
  // no changes are ignored and assumed (at least by this logic) to be correct.
  const NSInteger layerCountBefore = diff.oldPatch.layerHierarchy.identifierSet.count;
  const NSInteger layerCountAfter = diff.updatedPatch.layerHierarchy.identifierSet.count;
  NSInteger layerCountDelta = 0;

  for (DEPatchInstance *deleted in diff.deletedPatchInstances) {
    if (deleted.type == DEPatchTypeLayer) {
      // Confirm that deleted layer patches no longer exist in the parent's layer hierarchy.
      if ([diff.updatedPatch.layerHierarchy.identifierSet containsObject:@(deleted.identifier)]) {
        DECReportMustFix(@"Patch invalid with removed layer subpatch still in layer hierarchy: %llu.",
                         deleted.identifier);
        return NO;
      }

      layerCountDelta -= 1;
    }
  }
  for (DEPatchInstance *inserted in diff.insertedPatchInstances) {
    if (inserted.type == DEPatchTypeLayer) {
      // Confirm that inserted layer patches exist in the parent's layer hierarchy.
      if (![diff.updatedPatch.layerHierarchy.identifierSet containsObject:@(inserted.identifier)]) {
        DECReportMustFix(@"Patch invalid with added layer subpatch not in layer hierarchy: %llu.", inserted.identifier);
        return NO;
      }

      layerCountDelta += 1;
    }
  }
  for (DEInstanceDiff *changed in diff.changedPatches) {
    // This would account for the rare (non-existant?) case where a patch changes
    // from layer to non-layer or vice-versa
    if (changed.oldInstance.type == DEPatchTypeLayer) {
      layerCountDelta -= 1;
    }
    if (changed.updatedInstance.type == DEPatchTypeLayer) {
      layerCountDelta += 1;
    }
  }

  // If we had no layers before and added layers, there is an implicit root that will be added as well.
  if (layerCountBefore == 0 && layerCountDelta > 0) {
    layerCountDelta++;
  }

  // Confirm that the layers before/after match the computed delta from inserted/deleted patches.
  if ((layerCountAfter - layerCountBefore) != layerCountDelta) {
    DEReportMustFix(
      @"Patch invalid because it had %ld layers before, %ld layers after, and we expected it to change by %ld.",
      (long)layerCountBefore,
      (long)layerCountAfter,
      (long)layerCountDelta);
    return NO;
  } else {
    return YES;
  }
}

- (BOOL)_processNextRootPatchSlowerWithoutDiff:(DEPatchContainer *)rootPatch
{
  // Build up sets of used patch and port identifiers, so we can check for duplicates.
  folly::F14FastSet<DEIdentifier> currentContainerIDs(_previousPatchIDs.size());
  folly::F14FastSet<DEIdentifier> currentPortIDs(_previousPortIDs.size());

  // Make a copy of the previous port ids that we can remove from this every time we see
  // a port. The end result will be the set of ports that were removed.
  folly::F14FastSet<DEIdentifier> removedPortIDs = _previousPortIDs;

  // Checks if the identifier is already used, as a patch or port.
  const auto isIdentifierUsed = [&currentContainerIDs, &currentPortIDs](DEIdentifier identifier) -> BOOL {
    return (BOOL)(currentContainerIDs.find(identifier) != currentContainerIDs.end() ||
                  currentPortIDs.find(identifier) != currentPortIDs.end());
  };

  // Processes a port.
  const auto processPort = [&currentPortIDs, &removedPortIDs, &isIdentifierUsed](DEPortModel *const port) -> BOOL {
    DEIdentifier portID = port.identifier;

    // If the identifier is already used, then we have a duplicate and are invalid.
    if (isIdentifierUsed(portID)) {
      DECReportMustFix(@"Root patch invalid with duplicate identifier on port: %llu.", portID);
      return NO;
    }

    // Mark the port identifier as used.
    currentPortIDs.emplace(portID);

    // Remove this port from the set of removed port identifiers, since it still exists
    // and therefore is not removed.
    removedPortIDs.erase(portID);

    // If we got here, the port is valid!
    return YES;
  };

  // Processes array of ports, returning whether they were all valid.
  auto processPorts = [&processPort](NSArray<DEPortModel *> *const ports) -> BOOL {
    for (DEPortModel *const port in ports) {
      if (!processPort(port)) {
        return NO;
      }
    }
    return YES;
  };

  // Processes a patch, its ports, and subpatches recursively.
  std::function<bool(DEPatchModel *const, DEPatchModel *const)> processPatch;
  processPatch = [&currentContainerIDs, &processPatch, &processPorts, &isIdentifierUsed](
                   DEPatchModel *const patch, DEPatchModel *const parentPatch) -> BOOL {
    const DEIdentifier patchID = patch.identifier;

    // Confirm that inserted layer patches exist in the parent's layer hierarchy.
    if (parentPatch != nil && patch.type == DEPatchTypeLayer &&
        ![parentPatch.layerHierarchy.identifierSet containsObject:@(patchID)]) {
      DECReportMustFix(@"Patch invalid with layer subpatch not in layer hierarchy: %llu.", patchID);
      return NO;
    }

    // If the identifier is already used, then we have a duplicate and are invalid.
    if (isIdentifierUsed(patchID)) {
      DECReportMustFix(@"Root patch invalid with duplicate identifier on patch: %llu.", patchID);
      return NO;
    }

    // Mark the patch identifier as used.
    currentContainerIDs.emplace(patchID);

    // Check inputs and outputs, bail if either invalid.
    if (!processPorts(patch.inputs)) {
      return NO;
    }
    if (!processPorts(patch.outputs)) {
      return NO;
    }

    // Process subpatches
    for (DEPatchModel *const subpatch in patch.subpatches) {
      // Process the subpatch and bail if invalid.
      if (!processPatch(subpatch, patch)) {
        return NO;
      }
    }

    // If we got here, the port is valid!
    return YES;
  };

  // Start with the root patch of the insertion model which will process everything
  // and return whether it is valid.
  BOOL valid = processPatch(rootPatch, nil);
  if (valid) {
    // If we are valid, then we want to store the state from this processing, so that it
    // used to determine what changed this time and next time.

    // Store currentPortIDs so that we can use them to compute what was removed next time.
    _previousPortIDs = std::move(currentPortIDs);
    _previousPatchIDs = std::move(currentContainerIDs);
    _previousRootPatch = rootPatch;

    // Compute array of removed port ids.
    _removedPortIDs = diamond::NSArrayWriter(removedPortIDs, [](DEIdentifier identifier) { return @(identifier); });
  }
  return valid;
}

@end
