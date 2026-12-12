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

#import "DEPatchBackStack.h"

#import <vector>

#import <DEReportObjC/DEReportObjC.h>
#import <Model/DEPatchGraphSearchQuery.h>
#import <Model/DEPatchIndexPathModel.h>
#import <Model/DIdentifierMutableDictionary.h>
#import <Model/NSNumber+DEIdentifier.h>
#import <diamond/foundation/PatchIndexPath.h>

NS_ASSUME_NONNULL_BEGIN

/// Item on the stack inside a container that identifies the path to the current container.
struct DEPatchBackStackItem final {
  // The main identifier of this container.
  DEIdentifier containerID = DEIdentifierInvalid;
  // The renderer being used for this container. Inherits from parent if not root.
  DEIdentifier rendererID = DEIdentifierInvalid;
  // The path to this container instance.
  diamond::engine::PatchIndexPath path = {};
  // The loop count of the container instance. Used to know what loop indices are valid.
  NSUInteger loopCount;
};

@implementation DEPatchBackStack {
  // The root container identifier. Used when reseting to the root.
  DEIdentifier _rootContainerID;
  // The root renderer identifier. This can change based on which artboard
  // is currently selected. Used when reseting to the root.
  DEIdentifier _rootRendererID;
  // The stack of containers that have been visited.
  std::vector<DEPatchBackStackItem> _stack;
  // The stored focus for the last time we were in a container. Used to restore when revisiting.
  DIdentifierMutableDictionary<DEEditorFocus *> *_storedContainerFocus;
  // The stored the whole patch graph search query for the last time we were in a container. Used to restore when revisiting.
  DIdentifierMutableDictionary<DEPatchGraphSearchQuery *> *_storedSearchQuery;
  // The stored loop index from the last time we visited this container.
  DIdentifierMutableDictionary<NSNumber *> *_storedLoopIndex;
  // Observers of changes to the patch back stack.
  NSHashTable *_observers;
}

- (instancetype)init
{
  self = [super init];
  if (!self) {
    return nil;
  }

  _storedContainerFocus = [DIdentifierMutableDictionary new];
  _storedLoopIndex = [DIdentifierMutableDictionary new];
  _storedSearchQuery = [DIdentifierMutableDictionary new];
  _observers = [NSHashTable weakObjectsHashTable];

  return self;
}

- (void)setRootContainerID:(DEIdentifier)rootContainerID
{
  DEReportMustFixIf(_rootContainerID != DEIdentifierInvalid, @"Should only set the root container identifier once.");
  _rootContainerID = rootContainerID;
}

- (void)resetToContainerMainID:(DEIdentifier)containerMainID selectedRendererID:(DEIdentifier)selectedRendererID
{
  // Update the selected renderer for the root if this is it. Note that only
  // the root can change renderers when selecting different artboards.
  if (containerMainID == _rootContainerID) {
    _rootRendererID = selectedRendererID;
  }

  // If we are already at the container, then just return.
  if (_stack.size() == 1) {
    const auto &top = _stack.back();
    if (top.containerID == containerMainID && top.rendererID == selectedRendererID) {
      return;
    }
  }

  // Reset the stack to just this container main.
  _stack = {
    (DEPatchBackStackItem) {
      .containerID = containerMainID,
      .rendererID = selectedRendererID,
      .path = diamond::engine::emptyPatchIndexPath(),
      .loopCount = 1,
    },
  };

  [self _notifyObserversOfMutation];
}

- (void)pushContainerMainID:(DEIdentifier)containerMainID
        containerInstanceID:(DEIdentifier)containerInstanceID
                  loopCount:(NSUInteger)loopCount
{
  if (_stack.empty()) {
    DEReportMustFix(@"Cannot enter a container instance when not already inside a container.");
    return;
  }

  // Default to whatever loop index we used the last time we visited this container, if it fits the current
  NSUInteger loopIndex = [_storedLoopIndex objectForIdentifier:containerMainID].unsignedIntegerValue;
  if (loopIndex >= loopCount) {
    loopIndex = 0;
    [_storedLoopIndex removeEntriesForIdentifiers:[NSSet setWithObject:@(containerMainID)]];
  }

  const auto &parent = _stack.back();
  _stack.push_back({
    .containerID = containerMainID,
    .rendererID = parent.rendererID, // Inherit from parent
    .path = parent.path.child(containerInstanceID, loopIndex),
    .loopCount = loopCount,
  });

  [self _notifyObserversOfMutation];
}

- (void)changeToLoopIndex:(NSUInteger)loopIndex
{
  if (_stack.empty()) {
    DEReportMustFix(@"Cannot switch loop index when not already inside a container.");
    return;
  }

  auto &top = _stack.back();
  if (loopIndex >= top.loopCount) {
    DEReportMustFix(@"Cannot switch to a loop index greater than the known loop count.");
    return;
  }

  if (loopIndex == top.path.lastLoopIndex()) {
    return;
  }

  top.path = top.path.withLastLoopIndex(loopIndex);

  if (loopIndex) {
    [_storedLoopIndex setObject:@(loopIndex) forIdentifier:top.containerID];
  } else {
    [_storedLoopIndex removeEntriesForIdentifiers:[NSSet setWithObject:@(top.containerID)]];
  }

  [self _notifyObserversOfMutation];
}

- (void)removeContainerMainID:(DEIdentifier)containerMainID
{
  // You cannot remove the root, just skip.
  if (_rootContainerID == containerMainID) {
    DEReportMustFix(@"Asked to remove the root container id from patch back stack.");
    return;
  }

  // Clear any stored info.
  NSSet<NSNumber *> *containerMainIDSet = [NSSet setWithObject:@(containerMainID)];
  [_storedContainerFocus removeEntriesForIdentifiers:containerMainIDSet];
  [_storedLoopIndex removeEntriesForIdentifiers:containerMainIDSet];

  // If this is the active container, then switch to document root.
  if (!_stack.empty() && _stack.front().containerID == containerMainID) {
    [self _resetToRootContainer];
  }
}

- (DEIdentifier)baseContainerID
{
  return _stack.empty() ? DEIdentifierInvalid : _stack.front().containerID;
}

- (DEIdentifier)topContainerID
{
  return _stack.empty() ? DEIdentifierInvalid : _stack.back().containerID;
}

- (DEIdentifier)topRendererID
{
  return _stack.empty() ? DEIdentifierInvalid : _stack.back().rendererID;
}

- (nullable DEEditorFocus *)topFocus
{
  return [_storedContainerFocus objectForIdentifier:self.topContainerID];
}

- (nullable DEPatchIndexPathModel *)topObservedInstancePath
{
  return _stack.empty() ? nil : [DEPatchIndexPathModel modelWithEnginePatchIndexPath:_stack.back().path];
}

- (NSUInteger)topLoopIndex
{
  return _stack.empty() ? 0 : _stack.back().path.lastLoopIndex();
}

- (NSUInteger)topLoopCount
{
  return _stack.empty() ? 0 : _stack.back().loopCount;
}

- (nullable DEPatchGraphSearchQuery *)topSearchQuery
{
  return [_storedSearchQuery objectForIdentifier:self.topContainerID];
}

- (void)pop
{
  if (_stack.empty()) {
    // Nothing on the stack.
    DEReportMustFix(@"Cannot pop when there is nothing on the stack.");
  } else if (_stack.size() > 1) {
    // Multiple items in stack, so just pop the last one.
    _stack.pop_back();
    [self _notifyObserversOfMutation];
  } else {
    // Only one item on stack.
    if (_stack.back().containerID == _rootContainerID) {
      // Already on the root container, so nothing to pop.
    } else {
      // Not on the root container, so it is a component main, so switch to root.
      [self _resetToRootContainer];
    }
  }
}

- (void)popToContainerMainID:(DEIdentifier)containerMainID
{
  if (_stack.empty()) {
    DEReportMustFix(@"Cannot pop when there is nothing on the stack.");
    return;
  }

  bool stackChanged = false;

  // Pop until we find the container or exhaust the stack.
  while (!_stack.empty()) {
    if (_stack.back().containerID == containerMainID) {
      // Stop here as we found the container.
      break;
    }

    // Was not the container, so pop and repeat while loop.
    _stack.pop_back();
    stackChanged = true;
  }

  // If we exhausted the stack looking, then switch to the root.
  if (_stack.empty()) {
    [self _resetToRootContainer];
  } else if (stackChanged) {
    [self _notifyObserversOfMutation];
  }
}

- (BOOL)canPop
{
  if (_stack.empty()) {
    // Cannot pop if empty.
    return NO;
  } else if (_stack.size() > 1) {
    // Can always pop if more than one.
    return YES;
  } else {
    // If only one, then can pop if not the document container.
    return _stack.back().containerID != _rootContainerID;
  }
}

- (void)_resetToRootContainer
{
  [self resetToContainerMainID:_rootContainerID selectedRendererID:_rootRendererID];
}

#pragma mark - Focus

- (void)storeCurrentFocusForTopContainer:(DEEditorFocus *)currentFocus
{
  if (_stack.empty()) {
    DEReportMustFix(@"Cannot store focus when there is nothing on the stack.");
    return;
  }

  const DEIdentifier containerID = _stack.back().containerID;
  [_storedContainerFocus setObject:currentFocus forIdentifier:containerID];
}

#pragma mark - Patch graph search query

- (void)storeCurrentPatchGraphSearchQueryForTopContainer:(DEPatchGraphSearchQuery *)searchQuery
{
  if (_stack.empty()) {
    DEReportMustFix(@"Cannot store search query when there is nothing on the stack.");
    return;
  }

  const DEIdentifier containerID = _stack.back().containerID;
  [_storedSearchQuery setObject:searchQuery forIdentifier:containerID];
}

#pragma mark - Observation

- (void)addObserver:(id<DEPatchBackStackObserver>)observer
{
  NSParameterAssert(observer);
  [_observers addObject:observer];
}

- (void)removeObserver:(id<DEPatchBackStackObserver>)observer
{
  NSParameterAssert(observer);
  [_observers removeObject:observer];
}

- (void)_notifyObserversOfMutation
{
  for (id<DEPatchBackStackObserver> obs in _observers) {
    [obs patchBackStackUpdated:self];
  }
}

- (NSArray<NSNumber /* DEIdentifier */ *> *)identifiers
{
  // This wants the instance identifiers of everything except the last item.

  if (_stack.empty()) {
    DEReportMustFix(@"Cannot get identifiers when there is nothing on the stack.");
    return @[];
  }

  auto *identifiers = [NSMutableArray<NSNumber *> new];

  // Make sure the root is included at the front, if it will not be already.
  if (_stack.front().containerID != _rootContainerID) {
    [identifiers addObject:@(_rootContainerID)];
  }

  // Add all the identifiers in the stack.
  for (const auto &item : _stack) {
    [identifiers addObject:@(item.containerID)];
  }

  // We do not want to return the last item for this API, so pop it here.
  [identifiers removeLastObject];

  return identifiers;
}

@end

NS_ASSUME_NONNULL_END
