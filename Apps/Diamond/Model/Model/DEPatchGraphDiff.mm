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

#import "DEPatchGraphDiff.h"

#import <Model/DEConnectionModel.h>
#import <Model/DEDiffResult.h>
#import <Model/DEInstanceDiff.h>
#import <Model/DEPatchGraph.h>
#import <Model/DEPatchModel.h>

NS_ASSUME_NONNULL_BEGIN

typedef BOOL (^DiffFilter)(NSSet<id> *, NSSet<id> *, id);

#pragma mark DEPatchGraphDiff

@implementation DEPatchGraphDiff {
  NSSet<NSNumber *> *_Nullable _newlyConnectedPorts; // Lazily computed
  NSSet<NSNumber *> *_Nullable _newlyDisconnectedPorts; // Lazily computed
}

+ (nullable instancetype)diffChangesFromPatch:(DEPatchContainer *)oldPatch toPatch:(DEPatchContainer *)newPatch
{
  if (oldPatch && oldPatch.identifier != newPatch.identifier) {
    // We can't diff two patches that aren't actually the same
    return nil;
  }

  DEPatchGraphDiff *diff = [[self alloc] init];
  if (!diff) {
    return nil;
  }

  diff->_oldPatch = oldPatch;
  diff->_updatedPatch = newPatch;

  if (oldPatch.patchGraph.patches == newPatch.patchGraph.patches &&
      oldPatch.patchGraph.connections == newPatch.patchGraph.connections) {
    // Early exit if we know the diff will be empty based on pointer comparisons
    diff->_didAnythingChange = ![oldPatch isEqual:newPatch];
    return diff;
  }

  // Diff subpatches
  DEDiffResult<DEPatchInstance *> *patchDiff = [DEDiffResult
    diffResultForIdentifiableObjects:oldPatch.patchGraph.patches
                          newObjects:newPatch.patchGraph.patches
                  changedObjectBlock:^id _Nullable(DEPatchInstance *_Nonnull oldObj, DEPatchInstance *_Nonnull newObj) {
                    if (![newObj isEqual:oldObj]) {
                      return (id)[DEInstanceDiff diffChangesFromInstance:oldObj toInstance:newObj];
                    }
                    return nil;
                  }];
  diff->_insertedPatchInstances = patchDiff.added;
  diff->_changedPatches = patchDiff.changed;
  diff->_deletedPatchInstances = patchDiff.deleted;

  // Diff connections
  DEDiffResult<DEConnectionModel *> *connectionDiff =
    [DEDiffResult diffResultForNonIdentifiableObjects:oldPatch.patchGraph.connections
                                           newObjects:newPatch.patchGraph.connections];
  diff->_insertedOrChangedConnections = connectionDiff.added;
  diff->_deletedConnections = connectionDiff.deleted;

  if (diff.insertedPatchInstances.count > 0 || diff.changedPatches.count > 0 || diff.deletedPatchInstances.count > 0 ||
      diff.insertedOrChangedConnections.count > 0 || diff.deletedConnections.count > 0 ||
      ![oldPatch isEqual:newPatch]) {
    diff->_didAnythingChange = YES;
  }

  return diff;
}

- (BOOL)iterateDeletedPatches:(BOOL (^NS_NOESCAPE)(DEPatchInstance *))patchBlock
{
  for (DEPatchInstance *deletedPatch in self.deletedPatchInstances) {
    if (!patchBlock(deletedPatch)) {
      return NO;
    }
  }

  return YES;
}

- (BOOL)iterateInsertedPatches:(BOOL (^NS_NOESCAPE)(DEPatchInstance *))patchBlock
{
  for (DEPatchInstance *insertedPatch in self.insertedPatchInstances) {
    if (!patchBlock(insertedPatch)) {
      return NO;
    }
  }

  return YES;
}

- (void)iterateSelf:(void (^NS_NOESCAPE)(DEPatchGraphDiff *))patchBlock
  changedSubPatches:(void (^NS_NOESCAPE)(DEInstanceDiff *change))instanceBlock
{
  patchBlock(self);

  for (DEInstanceDiff *changed in self.changedPatches) {
    instanceBlock(changed);
  }
}

- (NSSet<NSNumber *> *)newlyConnectedInputPorts
{
  if (!_newlyConnectedPorts) {
    NSMutableSet<NSNumber *> *newlyConnected = [NSMutableSet set];
    for (DEConnectionModel *newConnection in self.insertedOrChangedConnections) {
      [newlyConnected addObject:@(newConnection.toPort)];
    }

    // Remove any which existed before
    for (DEConnectionModel *existingConnections in self.oldPatch.patchGraph.connections) {
      [newlyConnected removeObject:@(existingConnections.toPort)];
    }
    _newlyConnectedPorts = [newlyConnected copy];
  }
  return _newlyConnectedPorts;
}

- (NSSet<NSNumber *> *)newlyDisconnectedInputPorts
{
  if (!_newlyDisconnectedPorts) {
    NSMutableSet<NSNumber *> *newlyDisconnected = [NSMutableSet set];
    for (DEConnectionModel *deletedConnection in self.deletedConnections) {
      [newlyDisconnected addObject:@(deletedConnection.toPort)];
    }

    // Remove any that are still connected
    for (DEConnectionModel *remainingConnections in self.updatedPatch.patchGraph.connections) {
      [newlyDisconnected removeObject:@(remainingConnections.toPort)];
    }
    _newlyDisconnectedPorts = [newlyDisconnected copy];
  }
  return _newlyDisconnectedPorts;
}

@end

NS_ASSUME_NONNULL_END
