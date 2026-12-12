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

#import "DEUndoManager.h"

#import <objc/runtime.h>

#import <Foundation/Foundation.h>

#import <DEReportObjC/DEReportObjC.h>
#import <EditorUtils/DECoalescedUndoInfo.h>
#import <Log/DLog.h>
#import <DiamondPreferences/DEPreferences.h>
#import <Utils/NSTimer+DEWeakTarget.h>

static NSString *const kDEUndoGroupIdentifierUnknown = @"Unknown";

// External
NSString *const kDEUndoGroupIdentifierCanvasAlignLayers = @"CanvasAlignLayers";
NSString *const kDEUndoGroupIdentifierCanvasArtboardDragging = @"ArtboardDragging";
NSString *const kDEUndoGroupIdentifierCanvasEditorData = @"CanvasEditorData";
NSString *const kDEUndoGroupIdentifierCanvasManipulation = @"CanvasManipulation";
NSString *const kDEUndoGroupIdentifierCanvasStateResize = @"CanvasStateResize";
NSString *const kDEUndoGroupIdentifierCanvasTextLayer = @"CanvasTextLayer";
NSString *const kDEUndoGroupIdentifierCanvasTool = @"CanvasTool";
NSString *const kDEUndoGroupIdentifierConnectionDragging = @"ConnectionDragging";
NSString *const kDEUndoGroupIdentifierDiscretePortChange = @"DiscretePortChange";
NSString *const kDEUndoGroupIdentifierInsertInsertionModel = @"InsertInsertionModel";
NSString *const kDEUndoGroupIdentifierLogicInsertion = @"LogicInsertion";
NSString *const kDEUndoGroupIdentifierPasteLayerStyle = @"PasteLayerStyle";
NSString *const kDEUndoGroupIdentifierPatchDragging = @"PatchDragging";
NSString *const kDEUndoGroupIdentifierPatchPortCountChange = @"PatchPortCountChange";
NSString *const kDEUndoGroupIdentifierScrubbing = @"Scrubbing";
NSString *const kDEUndoGroupIdentifierToggleHitAreaSetupMode = @"ToggleHitAreaSetupMode";
NSString *const kDEUndoGroupIdentifierUpgrade = @"Upgrade";
NSString *const kDEUndoGroupInternalJSUpdate = @"JSPatchUpdate";

// Internal
NSString *const kDEUndoGroupIdentifierFlushCoalescedUndo = @"FlushCoalescedUndo";

static NSString *prettyCallStack(NSArray<NSString *> *stack, NSUInteger limit)
{
  NSMutableString *string = [NSMutableString string];

  NSString * (^prettify)(NSString *) = ^(NSString *s) {
    NSRange rangeOfMethod = [s rangeOfString:@"-"];
    if (rangeOfMethod.location == NSNotFound) {
      return s;
    }
    return [s substringFromIndex:rangeOfMethod.location];
  };

  // Blocklist certain methods as we don't care (they'll always be in the trace)
  static NSSet *blocklist = nil;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    blocklist =
      [NSSet setWithObjects:@"-[DEUndoManager", @"-[NSUndoManager", @"-[DEEditorViewController beginUndoGrouping", nil];
  });

  NSUInteger count = 0;
  for (NSString *callsite in stack) {
    NSString *pretty = prettify(callsite);
    BOOL valid = YES;
    for (NSString *block in blocklist) {
      if ([pretty hasPrefix:block]) {
        valid = NO;
        break;
      }
    }
    if (!valid) {
      continue;
    }
    [string appendFormat:@"%@\n", pretty];
    count++;
    if (count >= limit) {
      break;
    }
  }

  return [string copy];
}

@implementation DEUndoManager {
  // The system will automatically open undo groups for the run loop and other libraries
  // could also theoretically call into these and these may not come in order, so instead
  // of tracking them in the array, we just keep a count. (Notably, if we open an undo
  // group that extends beyond the current run loop, the system will open a default undo
  // group before us and close it before we do, which would be unbalanced.)
  NSUInteger _unknownUndoGroupOpenCount;

  NSString *_currentGroupIdentifier;
  NSMutableArray<NSString *> *_groupIdentifiers;

  DECoalescedUndoInfo *_coalescedChangesForCurrentUndoGroup;
  BOOL _flushCoalescedUndoWhenSomethingNewChanges;

  NSArray<NSString *> *_lastUndoGroupCallSite;
  NSMutableArray<NSString *> *_currentUndoStack;

  NSHashTable<id<DEUndoManagerObserver>> *_observerHashTable;
}

- (instancetype)init
{
  self = [super init];
  if (!self) {
    return nil;
  }

  _groupIdentifiers = [NSMutableArray new];
  _currentGroupIdentifier = kDEUndoGroupIdentifierUnknown;
  _observerHashTable = [NSHashTable weakObjectsHashTable];

  [self updateLevelsOfUndo];

  return self;
}

- (void)updateLevelsOfUndo
{
  self.levelsOfUndo = 500;
}

#pragma mark - Undo/Redo Grouping

- (void)beginUndoGrouping
{
  NSString *groupIdentifier = _currentGroupIdentifier;

  // Reset current group identifier for next time begin/end undo is called without identifier.
  _currentGroupIdentifier = kDEUndoGroupIdentifierUnknown;

  if (_flushCoalescedUndoWhenSomethingNewChanges) {
    [self _flushCoalescedChanges];
  }

  [super beginUndoGrouping];

  for (id<DEUndoManagerObserver> observer in _observerHashTable) {
    [observer undoManager:self didBeginUndoGroupWithIdentifier:groupIdentifier];
  }

  // Store the beginUndoGrouping identifier so that we can match it with an endUndoGrouping later.
  if ([groupIdentifier isEqualToString:kDEUndoGroupIdentifierUnknown]) {
    _unknownUndoGroupOpenCount++;
  } else {
    [_groupIdentifiers addObject:groupIdentifier];
  }

#if DEBUG
  // Store callsite for debugging.
  _lastUndoGroupCallSite = [NSThread callStackSymbols];
  [self _pushCallSite:prettyCallStack(_lastUndoGroupCallSite, 25)];
#endif
}

- (void)beginUndoGroupingWithIdentifier:(NSString *)groupIdentifier
{
  _currentGroupIdentifier = groupIdentifier;
  [self beginUndoGrouping];
}

- (void)endUndoGrouping
{
  NSString *groupIdentifier = _currentGroupIdentifier;

  // Reset current group identifier for next time begin/end undo is called without identifier.
  _currentGroupIdentifier = kDEUndoGroupIdentifierUnknown;

  // Check if this end has a matching begin.
  if ([groupIdentifier isEqualToString:kDEUndoGroupIdentifierUnknown]) {
    // Unknown identifier.
    if (_unknownUndoGroupOpenCount > 0) {
      // Matched, so decrement unknown count.
      _unknownUndoGroupOpenCount--;
    } else {
      // Unmatched, log and bail to avoid a crash in case there are no opened undo groups.
      DEReportMustFix(@"endUndoGrouping called with unmatched beginUndoGrouping. Open undo groups: %@.",
                      self._groupIdentifiersString);
    }
  } else if (![_groupIdentifiers containsObject:groupIdentifier]) {
    // Unmatched group identifier, so we don't know what to close out here.
    DEReportMustFix(@"Unmatched call to endUndoGrouping for \"%@\". Open undo groups: %@.",
                    groupIdentifier,
                    self._groupIdentifiersString);
  } else {
    // We have a specific undo group that exists in the open undo groups. This should be the last
    // one, if things are going well, but we will check so we can warn if it is found elsewhere.
    NSInteger indexToRemove =
      [_groupIdentifiers indexOfObjectWithOptions:NSEnumerationReverse
                                      passingTest:^BOOL(NSString *_Nonnull obj, NSUInteger idx, BOOL *_Nonnull stop) {
                                        return [obj isEqualToString:groupIdentifier];
                                      }];

    // Undo groups should be even in that we open/close them nested and do not close one before
    // closing all the ones opened within it. If this is not the last opened group, log a warning.
    DEReportMustFixIf(indexToRemove != _groupIdentifiers.count - 1,
                      @"Call to endUndoGrouping for \"%@\", but it is not the last opened "
                      @"undo group. This may be a bug; still closing out the most recently "
                      @"opened instance of this undo group. Open undo groups: %@.",
                      groupIdentifier,
                      self._groupIdentifiersString);

    // Remove the object from the open undo groups.
    if (indexToRemove < _groupIdentifiers.count) {
      [_groupIdentifiers removeObjectAtIndex:indexToRemove];
    }
  }

  // If we try to end an undo group but do not have any open undo groups, we will crash.
  // We should have warned about this above, so just make sure we don't continue.
  if (self.undoRegistrationEnabled && self.groupingLevel == 0) {
    DEReportMustFix(@"endUndoGrouping called with unmatched beginUndoGrouping.");
    return;
  }

#if DEBUG
  [self _popCallSite];
#endif

  if (self.groupingLevel == 1) {
    // Flush just before closing the last undo group
    [self _flushCoalescedChanges];
  }

  [super endUndoGrouping];

  for (id<DEUndoManagerObserver> observer in _observerHashTable) {
    [observer undoManager:self didEndUndoGroupWithIdentifier:groupIdentifier];
  }
}

- (void)endUndoGroupingWithIdentifier:(NSString *)groupIdentifier
{
  _currentGroupIdentifier = [groupIdentifier copy];
  [self endUndoGrouping];
}

- (void)_pushCallSite:(NSString *)callsite
{
  if (!_currentUndoStack) {
    _currentUndoStack = [NSMutableArray array];
  }
  if (_currentUndoStack.count == 0) {
    [_currentUndoStack addObject:callsite];
  } else {
    [_currentUndoStack insertObject:callsite atIndex:0];
  }
}

- (void)_popCallSite
{
  if (_currentUndoStack.count > 0) {
    [_currentUndoStack removeObjectAtIndex:0];
  }
}

- (void)_closeOpenUndoGroups
{
  // Close out all open groups; in reverse order to avoid complaining about unmatched.
  NSArray<NSString *> *openGroups = _groupIdentifiers.reverseObjectEnumerator.allObjects;
  [openGroups enumerateObjectsUsingBlock:^(NSString *_Nonnull groupIdentifier, NSUInteger idx, BOOL *_Nonnull stop) {
    self->_currentGroupIdentifier = groupIdentifier;
    [self endUndoGrouping];
  }];
}

- (NSString *)_groupIdentifiersString
{
  return _groupIdentifiers.count ? [_groupIdentifiers componentsJoinedByString:@", "] : @"none";
}

#pragma mark - Register Undo

- (id)prepareWithInvocationTarget:(id)target
{
  [self willRegisterUndo:@"InvocationTarget"];
  return [super prepareWithInvocationTarget:target];
}

- (void)registerUndoWithTarget:(id)target handler:(void (^)(id _Nonnull))undoHandler
{
  if (!self.undoRegistrationEnabled) {
    return;
  }
  [self willRegisterUndo:@"TargetHandler"];
  [super registerUndoWithTarget:target handler:undoHandler];
}

- (void)registerUndoWithTarget:(id)target
                       handler:(void (^)(id _Nonnull))undoHandler
               undoDescription:(NSString *)undoDescription
{
  if (!self.undoRegistrationEnabled) {
    return;
  }
  [self willRegisterUndo:undoDescription];
  [super registerUndoWithTarget:target handler:undoHandler];
}

- (void)registerUndoWithTarget:(id)target selector:(SEL)selector object:(id)anObject
{
  if (!self.undoRegistrationEnabled) {
    return;
  }
  [self willRegisterUndo:@"TargetSelectorObject"];
  [super registerUndoWithTarget:target selector:selector object:anObject];
}

#pragma mark - Undo/Redo

- (void)undo
{
  // In the editor, you cannot call undo via the menu hotkeys if canUndo is not true.
  // But if you programmatically call undo, it works fine. Enforcing this here makes
  // this easier to test and confirm how behavior would work.
  if (!self.canUndo) {
    return;
  }

  if (self.groupingLevel > 0) {
    DEReportMustFix(@"Trying to undo with open groups - this will crash so prevent this right now!");
    [self _closeOpenUndoGroups];
  }

  // Make sure we flush any coalesced values before an undo.
  [self _flushCoalescedChanges];

  [self willUndo];
  [super undo];
  [self didUndo];
}

- (void)redo
{
  if (self.groupingLevel > 0) {
    DEReportMustFix(@"Trying to redo with open groups - this will crash so prevent this right now!");
    [self _closeOpenUndoGroups];
  }

  // Make sure we flush any coalesced changes before a redo.
  [self _flushCoalescedChanges];

  [self willRedo];
  [super redo];
  [self didRedo];
}

- (void)undoWithoutAllowingRedoRegistration
{
  [self disableUndoRegistration];
  [self undo];
  [self enableUndoRegistration];
}

- (BOOL)canUndo
{
  // If we are coalescing changes, then undoing will undo them, but nothing will
  // be registered on the undo stack for them, so we must also allow undo when
  // there are changes being coalesced (in case there is no undo stack at all).
  return super.canUndo || _coalescedChangesForCurrentUndoGroup != nil;
}

#pragma mark - Coalesced Undo

- (void)registerUndoValue:(DEValue *)undoValue
                forPortID:(DEIdentifier)portID
     editingPortComponent:(NSUInteger)editingPortComponent
{
  if (!self.isUndoRegistrationEnabled) {
    return;
  }
  BOOL didBeginChanges = !_coalescedChangesForCurrentUndoGroup;
  if (!_coalescedChangesForCurrentUndoGroup) {
    _coalescedChangesForCurrentUndoGroup = [DECoalescedUndoInfo new];
  }

  // Check that we haven't already recorded something for this port (the first recorded change is the one we want for undo)
  const BOOL alreadyRegistered = [_coalescedChangesForCurrentUndoGroup hasRegisteredPortID:portID
                                                                                 component:editingPortComponent];
  if (!alreadyRegistered) { // This port hasn't been coalesced yet
    if (_flushCoalescedUndoWhenSomethingNewChanges && self.groupingLevel == 0) {
      // Something new has changed, so we flush the old coalesced changes and make a new one. No need to do this
      // if we are in an undo group, because those are performed together anyway
      [self _flushCoalescedChanges];

      // Try again, with a new coalesce group
      [self registerUndoValue:undoValue forPortID:portID editingPortComponent:editingPortComponent];
      return;
    }

    [_coalescedChangesForCurrentUndoGroup registerPortID:portID component:editingPortComponent];

    if (undoValue == nil) {
      // Record that the port was removed
      [_coalescedChangesForCurrentUndoGroup.portValuesToRemove addObject:@(portID)];
    } else {
      // Record the change in value
      _coalescedChangesForCurrentUndoGroup.portValuesToAdd[@(portID)] = undoValue;
    }
  }
  [self _addFocusAndSelectedRendererToCoalesceGroupIfNeeded];

  if (didBeginChanges) {
    [self didBeginCoalescingChanges:_coalescedChangesForCurrentUndoGroup];
  }
}

- (void)registerUndoComposition:(DEComposition *)currentComposition
{
  if (!self.undoRegistrationEnabled) {
    return;
  }
  BOOL didBeginChanges = !_coalescedChangesForCurrentUndoGroup;
  if (!_coalescedChangesForCurrentUndoGroup) {
    _coalescedChangesForCurrentUndoGroup = [DECoalescedUndoInfo new];
  }
  if (!_coalescedChangesForCurrentUndoGroup.composition) {
    if (_flushCoalescedUndoWhenSomethingNewChanges && self.groupingLevel == 0) {
      [self _flushCoalescedChanges];
      [self registerUndoComposition:currentComposition]; // Try again, with a new coalesce group
      return;
    }

    _coalescedChangesForCurrentUndoGroup.composition = currentComposition;
  }
  [self _addFocusAndSelectedRendererToCoalesceGroupIfNeeded];

  if (didBeginChanges) {
    [self didBeginCoalescingChanges:_coalescedChangesForCurrentUndoGroup];
  }
}

- (void)registerUndoDocumentColors:(DDocumentColors *)currentColors
{
  if (!self.undoRegistrationEnabled) {
    return;
  }
  BOOL didBeginChanges = !_coalescedChangesForCurrentUndoGroup;
  if (!_coalescedChangesForCurrentUndoGroup) {
    _coalescedChangesForCurrentUndoGroup = [DECoalescedUndoInfo new];
  }
  if (!_coalescedChangesForCurrentUndoGroup.documentColors) {
    if (_flushCoalescedUndoWhenSomethingNewChanges && self.groupingLevel == 0) {
      [self _flushCoalescedChanges];
      [self registerUndoDocumentColors:currentColors];
      return;
    }

    _coalescedChangesForCurrentUndoGroup.documentColors = currentColors;
  }
  [self _addFocusAndSelectedRendererToCoalesceGroupIfNeeded];

  if (didBeginChanges) {
    [self didBeginCoalescingChanges:_coalescedChangesForCurrentUndoGroup];
  }
}

- (void)_addFocusAndSelectedRendererToCoalesceGroupIfNeeded
{
  /*
   Saving the current focus to the undo state never opens a new coalesced group. It just adds to the
   current one if it a focus hasn't already been registered
   */
  if (_coalescedChangesForCurrentUndoGroup && !_coalescedChangesForCurrentUndoGroup.focus) {
    _coalescedChangesForCurrentUndoGroup.focus = _coalescedEditDelegate.focus;
    _coalescedChangesForCurrentUndoGroup.selectedRenderer = _coalescedEditDelegate.selectedRenderer;
  }
}

- (void)registerCoalescedUndoWhenSomethingNewChanges
{
  if (_coalescedChangesForCurrentUndoGroup) {
    if (!_flushCoalescedUndoWhenSomethingNewChanges) {
      _flushCoalescedUndoWhenSomethingNewChanges = YES;
      [self willRegisterCoalescedChangesWhenSomethingNewChanges:_coalescedChangesForCurrentUndoGroup];
    }
  } else {
    DEReportWarning(@"This should be called when some changes have already been coalesced.");
  }
}

/*
 This needs to be called before anything that would modify the undo stack. This includes:
 - A new undo being registered.
 - The current undo group being closed (but not when an undo group is opened)
 - Undo or redo being triggered
 */
- (void)_flushCoalescedChanges
{
  // If no coalesced values, then nothing to flush.
  if (_coalescedChangesForCurrentUndoGroup.portValuesToAdd.count == 0 &&
      _coalescedChangesForCurrentUndoGroup.portValuesToRemove.count == 0 &&
      _coalescedChangesForCurrentUndoGroup.composition == nil &&
      _coalescedChangesForCurrentUndoGroup.documentColors == nil) {
    // This is empty, so no need to register it
    _coalescedChangesForCurrentUndoGroup = nil;
    _flushCoalescedUndoWhenSomethingNewChanges = NO;
    return;
  }

  DECoalescedUndoInfo *coalescedUndo = _coalescedChangesForCurrentUndoGroup;
  _coalescedChangesForCurrentUndoGroup = nil;
  _flushCoalescedUndoWhenSomethingNewChanges = NO;

  // Temporarily turn of groupsByEvent and wrap this undo in its own group. We don't want
  // groupsByEvent, because it would tie this coalesced undo into any other undos that are
  // registered while the mouse is down.
  BOOL groupsByEvent = self.groupsByEvent;
  self.groupsByEvent = NO;
  [self beginUndoGroupingWithIdentifier:kDEUndoGroupIdentifierFlushCoalescedUndo];

  [self registerUndoWithTarget:self
                       handler:^(DEUndoManager *target) {
                         [target->_coalescedEditDelegate undoManager:target performCoalescedUndo:coalescedUndo];

                         // Any coalesced undo changes that are triggered by the undo itself need to be immediately
                         // flushed so they are registered as the redo action
                         [target _flushCoalescedChanges];
                       }
               undoDescription:[NSString stringWithFormat:@"CoalescedUndo %@", coalescedUndo]];

  [self endUndoGroupingWithIdentifier:kDEUndoGroupIdentifierFlushCoalescedUndo];
  self.groupsByEvent = groupsByEvent;
}

- (void)removeAllActions
{
  _coalescedChangesForCurrentUndoGroup = nil;
  [super removeAllActions];
}

#pragma mark - DEUndoManagerObserver

- (void)addObserver:(id<DEUndoManagerObserver>)observer
{
  [_observerHashTable addObject:observer];
}

- (void)removeObserver:(id<DEUndoManagerObserver>)observer
{
  [_observerHashTable removeObject:observer];
}

- (void)willUndo
{
  for (id<DEUndoManagerObserver> observer in _observerHashTable) {
    [observer undoManagerWillUndo:self];
  }
}

- (void)didUndo
{
  for (id<DEUndoManagerObserver> observer in _observerHashTable) {
    [observer undoManagerDidUndo:self];
  }
}

- (void)willRedo
{
  for (id<DEUndoManagerObserver> observer in _observerHashTable) {
    [observer undoManagerWillRedo:self];
  }
}

- (void)didRedo
{
  for (id<DEUndoManagerObserver> observer in _observerHashTable) {
    [observer undoManagerDidRedo:self];
  }
}

- (void)willRegisterUndo:(NSString *)undoDescription
{
  // Flush any coalesced edits before an undo is registered
  [self _flushCoalescedChanges];

  for (id<DEUndoManagerObserver> observer in _observerHashTable) {
    [observer undoManagerWillRegisterUndo:self undoDescription:undoDescription];
  }
}

- (void)didBeginCoalescingChanges:(DECoalescedUndoInfo *)undoInfo
{
  for (id<DEUndoManagerObserver> observer in _observerHashTable) {
    [observer undoManager:self didBeginCoalescingChanges:undoInfo];
  }
}

- (void)willRegisterCoalescedChangesWhenSomethingNewChanges:(DECoalescedUndoInfo *)undoInfo
{
  for (id<DEUndoManagerObserver> observer in _observerHashTable) {
    [observer undoManager:self willRegisterCoalescedChangesWhenSomethingNewChanges:undoInfo];
  }
}

@end
