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

#import "DEJNodeType.h"

@class DEJNode;

NS_ASSUME_NONNULL_BEGIN

/**
 * Captures a snapshot of a node's state for undo/redo operations.
 *
 * A snapshot captures:
 * - The node's type, key, and value
 * - Optionally, the node's children (deep snapshot)
 * - The parent reference and index in parent
 *
 * Snapshots are immutable once created and can be used to restore
 * a node to a previous state.
 */
@interface DEJNodeSnapshot : NSObject

#pragma mark - Properties

/// The type of the node at snapshot time.
@property (nonatomic, readonly) DEJNodeType type;

/// The key of the node at snapshot time.
@property (nullable, nonatomic, readonly, copy) NSString *key;

/// The value of the node at snapshot time.
@property (nullable, nonatomic, readonly, strong) id value;

/// Snapshots of children (if deep snapshot was requested).
@property (nonatomic, readonly) NSArray<DEJNodeSnapshot *> *childSnapshots;

/// The original node this snapshot was taken from (weak reference).
@property (nullable, nonatomic, readonly, weak) DEJNode *originalNode;

/// The parent node at snapshot time (weak reference).
@property (nullable, nonatomic, readonly, weak) DEJNode *parentNode;

/// The index in parent at snapshot time.
@property (nonatomic, readonly) NSUInteger indexInParent;

#pragma mark - Factory Methods

/**
 * Creates a shallow snapshot of a node (type, key, value only).
 *
 * @param node The node to snapshot.
 * @return A new snapshot capturing the node's scalar properties.
 */
+ (instancetype)snapshotWithNode:(DEJNode *)node;

/**
 * Creates a deep snapshot of a node including all children.
 *
 * @param node The node to snapshot.
 * @return A new snapshot capturing the entire subtree.
 */
+ (instancetype)deepSnapshotWithNode:(DEJNode *)node;

#pragma mark - Restoration

/**
 * Restores the original node to this snapshot's state.
 *
 * This only restores scalar properties (type, key, value).
 * For deep restoration, use -restoreTreeToNode:.
 */
- (void)restoreToNode:(DEJNode *)node;

/**
 * Restores the entire subtree to the snapshot state.
 *
 * This restores the node and recursively rebuilds children
 * from the child snapshots.
 */
- (void)restoreTreeToNode:(DEJNode *)node;

@end

NS_ASSUME_NONNULL_END
