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

#import "DEPortValuesManager.h"

#import <iostream>
#import <map>

#import <DEReportObjC/DEReportObjC.h>
#import <Model/DELayerPortModel.h>
#import <Model/DEMainLookup.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEPortBindingModel.h>
#import <Model/DEPortEditorData.h>
#import <Model/DEPortModel.h>
#import <Model/DIdentifierMutableDictionary.h>
#import <Model/NSNumber+DEIdentifier.h>
#import <folly/container/F14Map.h>

#import "DEValueGetter.h"
#import "DEValueSetter.h"
#import "DTemporaryCombinedDictionary.h"

NS_ASSUME_NONNULL_BEGIN

@interface DEPortValuesManager () <DEValueGetterDataSource, DEValueSetterDelegate>
@end

@implementation DEPortValuesManager {
  DIdentifierMutableDictionary<NSHashTable<id<DEPortValueObserver>> *> *_observers;
  NSSet<NSNumber *> *_excludedPorts;
  DEPatchContainer *_currentContainer;
  DIdentifierMutableDictionary<DEValue *> *_staticPortValues;
  DIdentifierMutableDictionary<DEValue *> *_enginePortValues;

  __weak id<DEPortValuesManagerDataSource> _dataSource;
  __weak id<DEMainLookup> _mainLookup;
  __weak id<DEPortValuesManagerDelegate> _delegate;

  BOOL _batchingPortValueChangeInforming;
  DIdentifierMutableDictionary<DEValue *> *_batchedPortValueChanges;
  NSMutableArray<NSNumber *> *_batchedPortValueRemovals;
}

- (instancetype)init
{
  return [self initWithDataSource:nil mainLookup:nil delegate:nil];
}

- (instancetype)initWithDataSource:(_Nullable id<DEPortValuesManagerDataSource>)dataSource
                        mainLookup:(_Nullable id<DEMainLookup>)mainLookup
                          delegate:(_Nullable id<DEPortValuesManagerDelegate>)delegate
{
  self = [super init];
  if (!self) {
    return nil;
  }

  _observers = [DIdentifierMutableDictionary new];
  _staticPortValues = [DIdentifierMutableDictionary new];
  _enginePortValues = [DIdentifierMutableDictionary new];
  _dataSource = dataSource;
  _mainLookup = mainLookup;
  _delegate = delegate;

  return self;
}

- (NSDictionary<NSNumber *, DEValue *> *)portValues
{
  // TODO: Remove this API
  return [DTemporaryCombinedDictionary combineFirstDictionary:[_staticPortValues immutableCopy]
                                             secondDictionary:[_enginePortValues immutableCopy]];
}

- (DIdentifierDictionary<DEValue *> *)staticPortValues
{
  return [_staticPortValues immutableCopy];
}

- (void)updateWithCurrentContainer:(DEPatchContainer *)currentContainer
{
  _currentContainer = currentContainer;
}

- (void)registerInitialValues:(nonnull NSDictionary<NSNumber *, DEValue *> *)portValues
{
  DEReportMustFixIf(_staticPortValues.count > 0,
                    @"Register initial values must be called before any other port values have been set");
  [self _updateWithPortChangeValues:portValues
             portsWithRemovedValues:nil
                     commitToEngine:NO
                       registerUndo:NO
                   breakConnections:NO];
}

- (void)updateWithEngineUpdatedPorts:(DIdentifierDictionary<DEValue *> *)engineChangedPortValues
              portsWithRemovedValues:(NSArray<NSNumber *> *)engineValuesRemoved
                   knownDynamicPorts:(NSMutableSet<NSNumber *> *)knownDynamicPorts
{
  [self _updateValuesAndBatchNotifyObservers:^{
    [engineChangedPortValues enumerateObjects:^(DEIdentifier portId, DEValue *_Nonnull newValue, BOOL *_Nonnull stop) {
      if (DEValue *staticValue = [self->_staticPortValues objectForIdentifier:portId]) {
        if ([knownDynamicPorts containsObject:@(portId)]) {
          // This is a dynamic port which we mistakenly had a static port value for
          [self->_staticPortValues setObject:nil forIdentifier:portId];
        } else {
          // If this is a static port value then we don't need to inform observers, because
          // they'll just see the static value anyway (which hasn't changed). No need to
          // store in engineValues either, because it will be shadowed.
          return;
        }
      } else {
        // Early exit without informing observers if the dynamic value hasn't changed
        DEValue *oldEngineValue = [self->_enginePortValues objectForIdentifier:portId];
        if (oldEngineValue == newValue || [oldEngineValue isEqualToDEValue:newValue]) {
          // Only skip if the source port is also the same, so we propagate changes.
          if (oldEngineValue.sourcePortID == newValue.sourcePortID) {
            return;
          }
        }
      }

      [self->_enginePortValues setObject:newValue forIdentifier:portId];
      [self _informObserversForPortId:portId changeToValue:newValue];
    }];

    // When a value is removed from the engine we also remove it from static values
    for (NSNumber *portIdNumber in engineValuesRemoved) {
      DEIdentifier portId = portIdNumber.deIdentifierValue;

      DEValue *oldValue =
        [self->_staticPortValues objectForIdentifier:portId] ?: [self->_enginePortValues objectForIdentifier:portId];
      if (!oldValue) {
        // Already removed
        continue;
      }
      [self->_staticPortValues setObject:nil forIdentifier:portId];
      [self->_enginePortValues setObject:nil forIdentifier:portId];

      [self _informObserversForPortId:portId changeToValue:nil];
    }
  }];
}

- (void)updateWithPortChangeValues:(nonnull NSDictionary<NSNumber *, DEValue *> *)portChangeValues
            portsWithRemovedValues:(nullable NSArray<NSNumber *> *)portsWithRemovedValues
                      registerUndo:(BOOL)registerUndo
                  breakConnections:(BOOL)breakConnections
{
  [self _updateWithPortChangeValues:portChangeValues
             portsWithRemovedValues:portsWithRemovedValues
                     commitToEngine:YES
                       registerUndo:registerUndo
                   breakConnections:breakConnections];
}

- (void)_updateWithPortChangeValues:(nonnull NSDictionary<NSNumber *, DEValue *> *)portChangeValues
             portsWithRemovedValues:(nullable NSArray<NSNumber *> *)portsWithRemovedValues
                     commitToEngine:(BOOL)commitToEngine
                       registerUndo:(BOOL)registerUndo
                   breakConnections:(BOOL)breakConnections
{
  [self _updateValuesAndBatchNotifyObservers:^{
    [portChangeValues enumerateKeysAndObjectsUsingBlock:^(
                        NSNumber *_Nonnull portIdNumber, DEValue *_Nonnull newValue, BOOL *_Nonnull stop) {
      [self _changePortID:portIdNumber.deIdentifierValue
                     toValue:newValue
              commitToEngine:commitToEngine
                registerUndo:registerUndo
            breakConnections:breakConnections
        editingPortComponent:NSNotFound];
    }];

    for (NSNumber *portIdNumber in portsWithRemovedValues) {
      [self _removeValueFromPortID:portIdNumber.deIdentifierValue
                    commitToEngine:commitToEngine
                      registerUndo:registerUndo
                  breakConnections:breakConnections];
    }
  }];
}

- (void)_changePortID:(DEIdentifier)portId
               toValue:(nonnull DEValue *)newValue
        commitToEngine:(BOOL)commitToEngine
          registerUndo:(BOOL)registerUndo
      breakConnections:(BOOL)breakConnections
  editingPortComponent:(NSUInteger)editingPortComponent
{
  DEValue *oldValue = [self->_staticPortValues objectForIdentifier:portId];
  if (oldValue == newValue || [oldValue isEqualToDEValue:newValue]) {
    return; // This one didn't actually change
  }

  // Set the source port of this value to this port, since setting statically here.
  newValue = [newValue valueWithSourcePortID:portId];

  [self->_staticPortValues setObject:newValue forIdentifier:portId];
  [self->_enginePortValues setObject:nil forIdentifier:portId];

  // Now, send to engine
  if (commitToEngine) {
    [self->_delegate portValuesManager:self
                           commitValue:newValue
                              toPortID:portId
                              oldValue:oldValue
                          registerUndo:registerUndo
                      breakConnections:breakConnections
                  editingPortComponent:editingPortComponent];
  }

  [self _informObserversForPortId:portId changeToValue:newValue];
}

- (void)_removeValueFromPortID:(DEIdentifier)portId
                commitToEngine:(BOOL)commitToEngine
                  registerUndo:(BOOL)registerUndo
              breakConnections:(BOOL)breakConnections
{
  // Find old value, if set in static or engine values, and clear from storage.
  DEValue *oldValue = [_staticPortValues objectForIdentifier:portId] ?: [_enginePortValues objectForIdentifier:portId];
  [_staticPortValues setObject:nil forIdentifier:portId];
  [_enginePortValues setObject:nil forIdentifier:portId];

  // Pass along change to delegate regardless of whether we found an old value.
  // This makes sure that if the port had a default value set that is being cleared,
  // we will register undo on this and remove the value that gets set on it.
  if (commitToEngine) {
    [_delegate portValuesManager:self
                     commitValue:nil
                        toPortID:portId
                        oldValue:oldValue
                    registerUndo:registerUndo
                breakConnections:breakConnections
            editingPortComponent:NSNotFound];
  }

  // If we found an old value, then we need to inform observers that it changed.
  if (oldValue) {
    [self _informObserversForPortId:portId changeToValue:nil];
  }
}

- (void)_updateValuesAndBatchNotifyObservers:(void(NS_NOESCAPE ^ _Nonnull)())updateBlock
{
  DEReportMustFixIfNotMainThread();

  if (_batchingPortValueChangeInforming) {
    DEReportMustFix(@"DEPortValuesManager wanted to batch port value change informing, but it already was batching.");
    return;
  }

  // Mark that we are batching
  _batchingPortValueChangeInforming = YES;

  // Do all the updates, notifying will be batched.
  updateBlock();

  // Inform batched port value changes, if any
  if (_batchedPortValueChanges != nil) {
    [_batchedPortValueChanges enumerateObjects:^(DEIdentifier portId, DEValue *_Nonnull toValue, BOOL *_Nonnull stop) {
      [self _actuallyInformObserversForPortId:portId changeToValue:toValue];
    }];
    _batchedPortValueChanges = nil;
  }

  // Inform batched port value removals, if any
  if (_batchedPortValueRemovals) {
    for (NSNumber *portIdNumber in _batchedPortValueRemovals) {
      [self _actuallyInformObserversForPortId:portIdNumber.deIdentifierValue changeToValue:nil];
    }
    _batchedPortValueRemovals = nil;
  }

  // Mark that we are no longer batching
  _batchingPortValueChangeInforming = NO;
}

- (void)_informObserversForPortId:(DEIdentifier)portId changeToValue:(nullable DEValue *)toValue
{
  DEReportMustFixIfNotMainThread();

  // Ignore excluded ports for observers
  if ([_excludedPorts containsObject:@(portId)]) {
    return;
  }

  if (_batchingPortValueChangeInforming) {
    // Batching, so save for later
    if (toValue) {
      // Has a value, so store the value as a change
      if (!_batchedPortValueChanges) {
        _batchedPortValueChanges = [DIdentifierMutableDictionary new];
      }
      _batchedPortValueChanges[portId] = toValue;
    } else {
      // No value, so store as a removal
      if (!_batchedPortValueRemovals) {
        _batchedPortValueRemovals = [NSMutableArray new];
      }
      [_batchedPortValueRemovals addObject:@(portId)];
    }
  } else {
    // Not batching, just inform immediately
    [self _actuallyInformObserversForPortId:portId changeToValue:toValue];
  }
}

- (void)_actuallyInformObserversForPortId:(DEIdentifier)portId changeToValue:(nullable DEValue *)toValue
{
  // Using allObjects here to create a copy and avoid
  // the issue of "Collection mutated while being enumerated"
  // As the observers can trigger some of the other methods like add/remove observer.
  auto *const observers = _observers[portId].allObjects;
  for (id<DEPortValueObserver> obs : observers) {
    [obs portValuesManager:self didChangePortValue:toValue forPortIdentifier:portId];
  }
}

#pragma mark - Value Helpers

NS_INLINE DEPatchPortPair patchAndPortForPortInCurrentContainer(DEIdentifier portId, DEPatchContainer *currentContainer)
{
  __block DEPatchInstance *patch = nil;
  __block DEPortModel *port = nil;

  [currentContainer findPortIdentifier:portId
                             withBlock:^(DEPortModel *p, DEPatchInstance *owner, BOOL isInput, NSUInteger idx) {
                               patch = owner;
                               port = p;
                             }];

  return {.patch = patch, .port = port};
}

- (nullable DEValue *)_readValueWithPatchPortPair:(const DEPatchPortPair &)pair component:(NSUInteger)component
{
  return [DEValueGetter getterWithDataSource:self
                                        port:pair.port
                                       patch:pair.patch
                                   component:component
                                     binding:[_dataSource portValuesManagerBindingModelForPort:pair.port.identifier
                                                                                         patch:pair.patch.identifier]
                                 canvasState:_currentCanvasState]
    .value;
}

#pragma mark - DEPortValueReader

- (nullable DEValue *)readValueForPort:(DEPortModel *)port ofPatch:(DEPatchInstance *)patch
{
  return [self _readValueWithPatchPortPair:{.patch = patch, .port = port} component:NSNotFound];
}

- (nullable DEValue *)readValueForPortIgnoringDefaultsComponentsAndAttributes:(DEIdentifier)portId
{
  return [self->_staticPortValues objectForIdentifier:portId] ?: [self->_enginePortValues objectForIdentifier:portId];
}

- (nullable DEValue *)slowerReadValueForPortIdentifier:(DEIdentifier)portId
{
  return [self _readValueWithPatchPortPair:patchAndPortForPortInCurrentContainer(portId, _currentContainer)
                                 component:NSNotFound];
}

- (nullable DEValue *)slowerReadValueForPortIdentifier:(DEIdentifier)portId component:(NSUInteger)component
{
  return [self _readValueWithPatchPortPair:patchAndPortForPortInCurrentContainer(portId, _currentContainer)
                                 component:component];
}

- (nullable DEValue *)readValueForPort:(DEPortModel *)port
                               ofPatch:(DEPatchInstance *)patch
                             component:(NSUInteger)component
{
  return [self _readValueWithPatchPortPair:{patch, port} component:component];
}

- (nullable DEValue *)readStaticValueForMainInputPort:(DEPortModel *)mainInputPort
                                  ofComponentInstance:(DEComponentInstance *)componentInstance
                                              inScope:(DEPatchContainer *)scope
{
  id<DEPatchMain> _Nullable main = [_mainLookup componentAndValuesForInstance:componentInstance];
  if (!main) {
    return nil;
  }
  DEIdentifierMap map = DEIdentifierMapForCopyingMainComponentToInstance(componentInstance.identifier, main.identifier);
  DEIdentifier instanceInputPortId = map(mainInputPort.identifier);
  return _staticPortValues[instanceInputPortId];
}

#pragma mark - DEValueGetterDataSource

- (DEValue *)valueGetterPortValueForPort:(DEPortModel *)port
{
  return [self readValueForPortIgnoringDefaultsComponentsAndAttributes:port.identifier] ?: port.defaultValue;
}

#pragma mark - DEPortValueWriter

- (nullable DEValueSetter *)_setterForPortAndPatchPair:(const DEPatchPortPair &)portPatchModel
                                             component:(NSUInteger)component
{
  // If we didn't find this patch or port yet we can just bail and return nil here
  if (!portPatchModel.patch) {
    return nil;
  }

  // Return a writer which can figure out where to write based on bindings etc.
  return [DEValueSetter
    setterWithDelegate:self
            targetPort:portPatchModel.port
                 patch:portPatchModel.patch
             component:component
        wholePortValue:[self _readValueWithPatchPortPair:portPatchModel component:NSNotFound /* Read the whole port! */]
           canvasState:_currentCanvasState
          bindingModel:[_dataSource portValuesManagerBindingModelForPort:portPatchModel.port.identifier
                                                                   patch:portPatchModel.patch.identifier]];
}

- (void)writeValue:(DEValue *)value forPort:(DEIdentifier)port
{
  [self writeValue:value component:NSNotFound forPort:port];
}

- (void)writeValue:(DEValue *)value component:(NSUInteger)component forPort:(DEIdentifier)port
{
  [self writeValue:value forPort:port component:component onRange:DEMaxRange];
}

- (void)writeValue:(DEValue *)value forPort:(DEIdentifier)port component:(NSUInteger)component onRange:(NSRange)range
{
  const auto &pair = patchAndPortForPortInCurrentContainer(port, _currentContainer);
  const auto valueSetter = [self _setterForPortAndPatchPair:pair component:component];
  [valueSetter setValue:value range:range];
}

#pragma mark - DEValueSetterDelegate/DataSource

- (void)valueSetter:(DEValueSetter *)setter
        writePortValue:(DEValue *)value
                  port:(DEPortModel *)port
                 patch:(DEPatchModel *)patch
  editingPortComponent:(NSUInteger)editingPortComponent
                 range:(NSRange)range
{
  [self _changePortID:port.identifier
                 toValue:value
          commitToEngine:YES
            registerUndo:YES
        breakConnections:YES
    editingPortComponent:editingPortComponent];
}

#pragma mark - Observers

- (void)addObserver:(id<DEPortValueObserver>)observer forPort:(DEIdentifier)portId
{
  NSHashTable<id<DEPortValueObserver>> *portObservers = _observers[portId];
  if (portObservers == nullptr) {
    portObservers = [NSHashTable weakObjectsHashTable];
    _observers[portId] = portObservers;
  }
  [portObservers addObject:observer];
}

- (void)removeObserver:(id<DEPortValueObserver>)observer
{
  // We have to go through all ports and remove this observer.
  [_observers enumerateObjects:^(DEIdentifier portID,
                                 NSHashTable<id<DEPortValueObserver>> *_Nonnull portObservers,
                                 BOOL *_Nonnull stop) {
    [portObservers removeObject:observer];
  }];
}

- (void)removeObserver:(id<DEPortValueObserver>)observer forPort:(DEIdentifier)portId
{
  // Remove on the specific port. If not observing, it will be a no-op, which is fine.
  NSHashTable<id<DEPortValueObserver>> *const portObservers = _observers[portId];
  [portObservers removeObject:observer];
}

- (void)copyFromObserver:(id<DEPortValueObserver>)fromObserver toObserver:(id<DEPortValueObserver>)toObserver
{
  [_observers enumerateObjects:^(DEIdentifier portID,
                                 NSHashTable<id<DEPortValueObserver>> *_Nonnull portObservers,
                                 BOOL *_Nonnull stop) {
    // We need to if it exists in allObjects as apparently checking in the NSHashTable
    // directly will not return true when the observer is in there.
    if ([portObservers.allObjects doesContain:fromObserver]) {
      [portObservers addObject:toObserver];
    }
  }];
}

- (void)excludeNotificationChangesOnPorts:(nullable NSSet<NSNumber *> *)ports
{
  _excludedPorts = ports;
}

@end

NS_ASSUME_NONNULL_END
