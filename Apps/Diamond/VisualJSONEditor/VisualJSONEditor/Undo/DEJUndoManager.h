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

@class DEJNode;
@class DEJNodeSnapshot;

NS_ASSUME_NONNULL_BEGIN

/**
 * Enum representing the types of undo operations supported.
 */
typedef NS_ENUM(NSInteger, DEJUndoOperation) {
  DEJUndoOperationAdd, // Adding a node
  DEJUndoOperationDelete, // Deleting a node
  DEJUndoOperationModifyKey, // Changing a node's key
  DEJUndoOperationModifyValue, // Changing a node's value
  DEJUndoOperationModifyType, // Changing a node's type
  DEJUndoOperationMove, // Moving a node (drag & drop)
  DEJUndoOperationCut, // Cut operation
  DEJUndoOperationPaste, // Paste operation
};

/**
 * Returns a human-readable name for the given undo operation.
 */
NSString *DEJUndoOperationName(DEJUndoOperation operation);

#pragma mark - Undo Manager Delegate

/**
 * Delegate protocol for undo manager events.
 */
@protocol DEJUndoManagerDelegate <NSObject>

/// Called after an undo or redo operation completes.
- (void)undoManagerDidUndoOrRedo;

@end

#pragma mark - Undo Manager

/**
 * Manages undo/redo operations for JSON document editing.
 *
 * This class wraps NSUndoManager and provides JSON-specific undo functionality.
 * It tracks changes to nodes and allows undoing/redoing edits.
 */
@interface DEJUndoManager : NSObject

#pragma mark - Properties

/// The underlying NSUndoManager.
@property (nonatomic, readonly, strong) NSUndoManager *undoManager;

/// Delegate for undo manager events.
@property (nullable, nonatomic, weak) id<DEJUndoManagerDelegate> delegate;

/// Whether undo registration is currently enabled.
@property (nonatomic, readonly) BOOL isUndoRegistrationEnabled;

#pragma mark - Initialization

/**
 * Creates a new undo manager.
 */
- (instancetype)init;

#pragma mark - Undo Registration Control

/**
 * Temporarily disables undo registration.
 *
 * Call this before making changes that should not be undoable.
 * Must be balanced with -enableUndoRegistration.
 */
- (void)disableUndoRegistration;

/**
 * Re-enables undo registration after a call to -disableUndoRegistration.
 */
- (void)enableUndoRegistration;

/**
 * Begins an undo grouping.
 *
 * All changes registered until -endUndoGrouping are treated as a single undo unit.
 */
- (void)beginUndoGrouping;

/**
 * Ends an undo grouping.
 */
- (void)endUndoGrouping;

#pragma mark - Registration Methods

/**
 * Registers an undo operation for modifying a node's key.
 *
 * @param node The node whose key was modified.
 * @param oldKey The previous key value.
 */
- (void)registerKeyChangeForNode:(DEJNode *)node oldKey:(nullable NSString *)oldKey;

/**
 * Registers an undo operation for modifying a node's value.
 *
 * @param node The node whose value was modified.
 * @param oldValue The previous value.
 */
- (void)registerValueChangeForNode:(DEJNode *)node oldValue:(nullable id)oldValue;

/**
 * Registers an undo operation for modifying a node's type.
 *
 * @param node The node whose type was modified.
 * @param snapshot A deep snapshot of the node before the type change.
 */
- (void)registerTypeChangeForNode:(DEJNode *)node beforeSnapshot:(DEJNodeSnapshot *)snapshot;

/**
 * Registers an undo operation for adding a node.
 *
 * @param node The node that was added.
 * @param parent The parent node it was added to.
 * @param index The index where it was added.
 */
- (void)registerAddNode:(DEJNode *)node toParent:(DEJNode *)parent atIndex:(NSUInteger)index;

/**
 * Registers an undo operation for deleting a node.
 *
 * @param snapshot A deep snapshot of the node before deletion.
 * @param parent The parent node it was removed from.
 * @param index The index where it was located.
 */
- (void)registerDeleteNodeWithSnapshot:(DEJNodeSnapshot *)snapshot
                            fromParent:(DEJNode *)parent
                               atIndex:(NSUInteger)index;

/**
 * Registers an undo operation for moving a node.
 *
 * @param node The node that was moved.
 * @param oldParent The previous parent.
 * @param oldIndex The previous index.
 * @param newParent The new parent.
 * @param newIndex The new index.
 */
- (void)registerMoveNode:(DEJNode *)node
              fromParent:(DEJNode *)oldParent
                 atIndex:(NSUInteger)oldIndex
                toParent:(DEJNode *)newParent
                 atIndex:(NSUInteger)newIndex;

#pragma mark - Undo/Redo Actions

/// Whether an undo operation is available.
@property (nonatomic, readonly) BOOL canUndo;

/// Whether a redo operation is available.
@property (nonatomic, readonly) BOOL canRedo;

/// The title for the next undo operation.
@property (nullable, nonatomic, readonly) NSString *undoMenuItemTitle;

/// The title for the next redo operation.
@property (nullable, nonatomic, readonly) NSString *redoMenuItemTitle;

/**
 * Performs an undo operation if one is available.
 */
- (void)undo;

/**
 * Performs a redo operation if one is available.
 */
- (void)redo;

/**
 * Removes all undo/redo history.
 */
- (void)removeAllActions;

@end

NS_ASSUME_NONNULL_END
