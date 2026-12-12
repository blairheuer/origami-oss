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

#import "DEJUndoManager.h"

#import "DEJNode.h"
#import "DEJNodeSnapshot.h"

NSString *DEJUndoOperationName(DEJUndoOperation operation)
{
  switch (operation) {
    case DEJUndoOperationAdd:
      return @"Add";
    case DEJUndoOperationDelete:
      return @"Delete";
    case DEJUndoOperationModifyKey:
      return @"Change Key";
    case DEJUndoOperationModifyValue:
      return @"Change Value";
    case DEJUndoOperationModifyType:
      return @"Change Type";
    case DEJUndoOperationMove:
      return @"Move";
    case DEJUndoOperationCut:
      return @"Cut";
    case DEJUndoOperationPaste:
      return @"Paste";
    default:
      return @"Edit";
  }
}

@interface DEJUndoManager ()
@property (nonatomic, readwrite, strong) NSUndoManager *undoManager;
@property (nonatomic, assign) NSInteger disableCount;
@end

@implementation DEJUndoManager

#pragma mark - Initialization

- (instancetype)init
{
  if (self = [super init]) {
    _undoManager = [[NSUndoManager alloc] init];
    _disableCount = 0;
  }
  return self;
}

#pragma mark - Undo Registration Control

- (BOOL)isUndoRegistrationEnabled
{
  return _disableCount == 0;
}

- (void)disableUndoRegistration
{
  _disableCount++;
  [_undoManager disableUndoRegistration];
}

- (void)enableUndoRegistration
{
  if (_disableCount > 0) {
    _disableCount--;
    [_undoManager enableUndoRegistration];
  }
}

- (void)beginUndoGrouping
{
  [_undoManager beginUndoGrouping];
}

- (void)endUndoGrouping
{
  [_undoManager endUndoGrouping];
}

#pragma mark - Registration Methods

- (void)registerKeyChangeForNode:(DEJNode *)node oldKey:(NSString *)oldKey
{
  if (!self.isUndoRegistrationEnabled) {
    return;
  }

  NSString *newKey = node.key;
  [[_undoManager prepareWithInvocationTarget:self] _undoKeyChangeForNode:node fromKey:newKey toKey:oldKey];
  [_undoManager setActionName:DEJUndoOperationName(DEJUndoOperationModifyKey)];
}

- (void)_undoKeyChangeForNode:(DEJNode *)node fromKey:(NSString *)fromKey toKey:(NSString *)toKey
{
  // Register redo
  [[_undoManager prepareWithInvocationTarget:self] _undoKeyChangeForNode:node fromKey:toKey toKey:fromKey];
  [_undoManager setActionName:DEJUndoOperationName(DEJUndoOperationModifyKey)];

  // Perform the undo
  node.key = toKey;
  [self _notifyDelegate];
}

- (void)registerValueChangeForNode:(DEJNode *)node oldValue:(id)oldValue
{
  if (!self.isUndoRegistrationEnabled) {
    return;
  }

  id newValue = node.value;
  [[_undoManager prepareWithInvocationTarget:self] _undoValueChangeForNode:node fromValue:newValue toValue:oldValue];
  [_undoManager setActionName:DEJUndoOperationName(DEJUndoOperationModifyValue)];
}

- (void)_undoValueChangeForNode:(DEJNode *)node fromValue:(id)fromValue toValue:(id)toValue
{
  // Register redo
  [[_undoManager prepareWithInvocationTarget:self] _undoValueChangeForNode:node fromValue:toValue toValue:fromValue];
  [_undoManager setActionName:DEJUndoOperationName(DEJUndoOperationModifyValue)];

  // Perform the undo
  node.value = toValue;
  [self _notifyDelegate];
}

- (void)registerTypeChangeForNode:(DEJNode *)node beforeSnapshot:(DEJNodeSnapshot *)snapshot
{
  if (!self.isUndoRegistrationEnabled) {
    return;
  }

  DEJNodeSnapshot *afterSnapshot = [DEJNodeSnapshot deepSnapshotWithNode:node];
  [[_undoManager prepareWithInvocationTarget:self] _undoTypeChangeForNode:node
                                                             fromSnapshot:afterSnapshot
                                                               toSnapshot:snapshot];
  [_undoManager setActionName:DEJUndoOperationName(DEJUndoOperationModifyType)];
}

- (void)_undoTypeChangeForNode:(DEJNode *)node
                  fromSnapshot:(DEJNodeSnapshot *)fromSnapshot
                    toSnapshot:(DEJNodeSnapshot *)toSnapshot
{
  // Register redo
  [[_undoManager prepareWithInvocationTarget:self] _undoTypeChangeForNode:node
                                                             fromSnapshot:toSnapshot
                                                               toSnapshot:fromSnapshot];
  [_undoManager setActionName:DEJUndoOperationName(DEJUndoOperationModifyType)];

  // Perform the undo - restore the entire subtree
  [toSnapshot restoreTreeToNode:node];
  [self _notifyDelegate];
}

- (void)registerAddNode:(DEJNode *)node toParent:(DEJNode *)parent atIndex:(NSUInteger)index
{
  if (!self.isUndoRegistrationEnabled) {
    return;
  }

  DEJNodeSnapshot *snapshot = [DEJNodeSnapshot deepSnapshotWithNode:node];
  [[_undoManager prepareWithInvocationTarget:self] _undoAddNodeWithSnapshot:snapshot fromParent:parent atIndex:index];
  [_undoManager setActionName:DEJUndoOperationName(DEJUndoOperationAdd)];
}

- (void)_undoAddNodeWithSnapshot:(DEJNodeSnapshot *)snapshot fromParent:(DEJNode *)parent atIndex:(NSUInteger)index
{
  // Register redo (re-add the node)
  [[_undoManager prepareWithInvocationTarget:self] _redoAddNodeWithSnapshot:snapshot toParent:parent atIndex:index];
  [_undoManager setActionName:DEJUndoOperationName(DEJUndoOperationAdd)];

  // Perform the undo - remove the node
  if (index < parent.childCount) {
    [parent removeChildAtIndex:index];
  }
  [self _notifyDelegate];
}

- (void)_redoAddNodeWithSnapshot:(DEJNodeSnapshot *)snapshot toParent:(DEJNode *)parent atIndex:(NSUInteger)index
{
  // Register undo again
  [[_undoManager prepareWithInvocationTarget:self] _undoAddNodeWithSnapshot:snapshot fromParent:parent atIndex:index];
  [_undoManager setActionName:DEJUndoOperationName(DEJUndoOperationAdd)];

  // Perform the redo - recreate and add the node
  DEJNode *node = [DEJNode nodeWithType:snapshot.type];
  [snapshot restoreTreeToNode:node];
  [parent insertChild:node atIndex:index];
  [self _notifyDelegate];
}

- (void)registerDeleteNodeWithSnapshot:(DEJNodeSnapshot *)snapshot
                            fromParent:(DEJNode *)parent
                               atIndex:(NSUInteger)index
{
  if (!self.isUndoRegistrationEnabled) {
    return;
  }

  [[_undoManager prepareWithInvocationTarget:self] _undoDeleteNodeWithSnapshot:snapshot toParent:parent atIndex:index];
  [_undoManager setActionName:DEJUndoOperationName(DEJUndoOperationDelete)];
}

- (void)_undoDeleteNodeWithSnapshot:(DEJNodeSnapshot *)snapshot toParent:(DEJNode *)parent atIndex:(NSUInteger)index
{
  // Register redo (re-delete the node)
  [[_undoManager prepareWithInvocationTarget:self] _redoDeleteNodeFromParent:parent atIndex:index snapshot:snapshot];
  [_undoManager setActionName:DEJUndoOperationName(DEJUndoOperationDelete)];

  // Perform the undo - recreate and re-add the node
  DEJNode *node = [DEJNode nodeWithType:snapshot.type];
  [snapshot restoreTreeToNode:node];
  [parent insertChild:node atIndex:index];
  [self _notifyDelegate];
}

- (void)_redoDeleteNodeFromParent:(DEJNode *)parent atIndex:(NSUInteger)index snapshot:(DEJNodeSnapshot *)snapshot
{
  // Register undo again
  [[_undoManager prepareWithInvocationTarget:self] _undoDeleteNodeWithSnapshot:snapshot toParent:parent atIndex:index];
  [_undoManager setActionName:DEJUndoOperationName(DEJUndoOperationDelete)];

  // Perform the redo - remove the node
  if (index < parent.childCount) {
    [parent removeChildAtIndex:index];
  }
  [self _notifyDelegate];
}

- (void)registerMoveNode:(DEJNode *)node
              fromParent:(DEJNode *)oldParent
                 atIndex:(NSUInteger)oldIndex
                toParent:(DEJNode *)newParent
                 atIndex:(NSUInteger)newIndex
{
  if (!self.isUndoRegistrationEnabled) {
    return;
  }

  [[_undoManager prepareWithInvocationTarget:self] _undoMoveNode:node
                                                      fromParent:newParent
                                                         atIndex:newIndex
                                                        toParent:oldParent
                                                         atIndex:oldIndex];
  [_undoManager setActionName:DEJUndoOperationName(DEJUndoOperationMove)];
}

- (void)_undoMoveNode:(DEJNode *)node
           fromParent:(DEJNode *)fromParent
              atIndex:(NSUInteger)fromIndex
             toParent:(DEJNode *)toParent
              atIndex:(NSUInteger)toIndex
{
  // Register redo
  [[_undoManager prepareWithInvocationTarget:self] _undoMoveNode:node
                                                      fromParent:toParent
                                                         atIndex:toIndex
                                                        toParent:fromParent
                                                         atIndex:fromIndex];
  [_undoManager setActionName:DEJUndoOperationName(DEJUndoOperationMove)];

  // Perform the undo - move the node back
  [fromParent removeChild:node];
  [toParent insertChild:node atIndex:toIndex];
  [self _notifyDelegate];
}

#pragma mark - Undo/Redo Actions

- (BOOL)canUndo
{
  return [_undoManager canUndo];
}

- (BOOL)canRedo
{
  return [_undoManager canRedo];
}

- (NSString *)undoMenuItemTitle
{
  return [_undoManager undoMenuItemTitle];
}

- (NSString *)redoMenuItemTitle
{
  return [_undoManager redoMenuItemTitle];
}

- (void)undo
{
  [_undoManager undo];
}

- (void)redo
{
  [_undoManager redo];
}

- (void)removeAllActions
{
  [_undoManager removeAllActions];
}

#pragma mark - Private

- (void)_notifyDelegate
{
  if ([self.delegate respondsToSelector:@selector(undoManagerDidUndoOrRedo)]) {
    [self.delegate undoManagerDidUndoOrRedo];
  }
}

@end
