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

#import <Foundation/Foundation.h>

#import <Model/DEIdentifier.h>

@class DEConnectionModel;
@class DEInstanceDiff;
@class DEPatchContainer;
@class DEPatchInstance;

NS_ASSUME_NONNULL_BEGIN

/**
 This diff is for a single container with recursive diffs for recursive containers.
 */
@interface DEPatchGraphDiff : NSObject

+ (nullable instancetype)diffChangesFromPatch:(DEPatchContainer *)oldPatch toPatch:(DEPatchContainer *)newPatch;

@property (nonatomic, readonly) DEPatchContainer *oldPatch;

@property (nonatomic, readonly) DEPatchContainer *updatedPatch;

/**
 Note this only contains the direct children which have been inserted. To find *all* inserted patches you must recurse
 on any containers which are in this set.
 */
@property (nonatomic, readonly) NSSet<DEPatchInstance *> *insertedPatchInstances;

/**
 This contains any direct children which have changed. If the child itself is a container then the diff will contain
 the changes to that container's children.
 */
@property (nonatomic, readonly) NSArray<DEInstanceDiff *> *changedPatches;

/**
 Note this only contains the direct children which have been deleted. To find *all* deleted patches you must recurse
 on any containers which are in this set.
 */
@property (nonatomic, readonly) NSSet<DEPatchInstance *> *deletedPatchInstances;

/**
 This contains only the connections which have changed in this patch directly. To find all changed connections
 you must recursively look at the diffs within changedPatches as well.
 Only containers can have changed connections, so for convienience the initializer also returns a dictionary of
 all container diffs (which excludes the changed leaf patches which can't have connections).
 */
@property (nonatomic, readonly) NSSet<DEConnectionModel *> *insertedOrChangedConnections;
@property (nonatomic, readonly) NSSet<DEConnectionModel *> *deletedConnections;

/*
 Returns a set of input ports which were not connected before but now they have a connection.
 */
- (NSSet<NSNumber *> *)newlyConnectedInputPorts;

/*
 Returns a set of input ports which were connected before but now they are not connected.
 */
- (NSSet<NSNumber *> *)newlyDisconnectedInputPorts;

@property (nonatomic, readonly, assign) BOOL didAnythingChange;

/*
 * This will call the block on every patch which has been deleted in this diff.
 * @param patchBlock Block that is called on each deleted patch. Return whether to continue enumeration.
 * @return Whether the iteration completed through all patches.
 */
- (BOOL)iterateDeletedPatches:(BOOL (^NS_NOESCAPE)(DEPatchInstance *deletedPatch))patchBlock;

/*
 * This will call the block on every patch which has been inserted in this diff.
 * @param patchBlock Block that is called on each inserted patch. Return whether to continue enumeration.
 * @return Whether the iteration completed through all patches.
 */
- (BOOL)iterateInsertedPatches:(BOOL (^NS_NOESCAPE)(DEPatchInstance *insertedPatch))patchBlock;

/*
 * This will call the block first with this diff, and then iterate for every changed subpatch.
 */
- (void)iterateSelf:(void (^NS_NOESCAPE)(DEPatchGraphDiff *change))patchBlock
  changedSubPatches:(void (^NS_NOESCAPE)(DEInstanceDiff *change))instanceBlock;

@end

NS_ASSUME_NONNULL_END
