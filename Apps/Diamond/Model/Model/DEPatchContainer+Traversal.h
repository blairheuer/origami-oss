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

#import <Model/DEPatchModel.h>

NS_ASSUME_NONNULL_BEGIN

// Defines ways to easily traverse a graph model and perform some conditions

typedef NS_ENUM(NSUInteger, DETraversalAction) {
  DETraversalActionTraverse, // Continue traversal downstream
  DETraversalActionStop, // Stop traversing this path
};

typedef DETraversalAction (^DETraversedBlock)(DEPatchInstance *connectedPatch, DEConnectionModel *traversedConnection);
typedef DEPortModel *_Nullable (^DEBackwardsWalkTraversedBlock)(DEPatchInstance *connectedPatch,
                                                                DEConnectionModel *traversedConnection);

@interface DEPatchContainer (Traversal)

/**
 Traverses all output connections recursively from component. Every time a connection is traversed
 the block is called, allowing the traversal to either continue, or stop traversing this path
 allowing the next path to start traversal


@param patch The patch to start traversal from
@param block A block that's called each time we come to a patch. You can choose to continue or stop based on the return value
 */

- (void)traverseConnectionsViaPort:(DEPortModel *)port traversedBlock:(DETraversedBlock)block;

/*
Traverses all output connections recursively from patch. Every time a connection is traversed
the block is called, allowing the traversal to either continue, or stop traversing this path
allowing the next path to start traversal

@param patch The patch to start traversal from
@param block A block that's called each time we come to a patch. You can choose to continue or stop based on the return value
*/
- (void)traverseConnectionsFromPatchInstance:(DEPatchInstance *)patchInstance traversedBlock:(DETraversedBlock)block;

/**
 Same as above but only traverses from one output of the specified patch

 @param patch The patch to start traversal from
 @param port The port to traverse from
 @param block A block that's called each time we come to a patch. You can choose to continue or stop based on the return value
 */
- (void)traverseConnectionsFromPatchInstance:(DEPatchInstance *)patchInstance
                                        port:(DEPortModel *)port
                              traversedBlock:(DETraversedBlock)block;

/**
 Starting from a port on a patch, this will walk backwards by finding the connection plugged in and visiting the patch before.
 The block that's called allows you to choose what port to walk back next (or nil to abort traversal!)

 @param port The port to start walking backwards from
 @param block A block called each time we run into a patch. You can return a new port from the patch to keep traversing or nil to end
 */
- (void)traverseBackwardsFromPort:(DEPortModel *)port traversedBlock:(DEBackwardsWalkTraversedBlock)block;

@end

NS_ASSUME_NONNULL_END
