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

#import <Model/DEIdentifier.h>
#import <Model/DEPortValueReader.h>
#import <Model/DEPortValueWriter.h>
#import <Model/DEValue.h>
#import <Model/DIdentifierMutableDictionary.h>
#import <Utils/DDefines.h>

@class DEPortBindingModel;
@class DEPortValuesManager;

@protocol DEMainLookup;
@protocol DEPortValueObserver;

NS_ASSUME_NONNULL_BEGIN

/**
 This protocol provides information to the port values manager and should be consumed by an object owning the port values manager
 */
@protocol DEPortValuesManagerDataSource <NSObject>
- (nullable DEPortBindingModel *)portValuesManagerBindingModelForPort:(DEIdentifier)portId patch:(DEIdentifier)patchId;
@end

/**
 This protocol bridges logic for setting values to the actual engine where values are the source of truth
 */
@protocol DEPortValuesManagerDelegate;

#pragma mark - DEPortValuesManager

D_FINAL_CLASS
/**
 The port values manager is your main interface with reading/writing port values.
 The port values manager can also help observe the correct ports when layer bindings are involved
 */
@interface DEPortValuesManager : NSObject <DEPortValueReader, DEPortValueWriter>

D_INIT_AND_NEW_UNAVAILABLE

/**
 Creates a new port values manager with a data source, which is required to answer questions for reading/writing values

 @param dataSource The data source for the port values manager
 @param mainLookup The means to find the main of a given instance
 @param delegate A bridge between logic in the port values manager and the actual engine
 @return An instance of the port values manager ready to read/write/manage ports!
 */
- (instancetype)initWithDataSource:(_Nullable id<DEPortValuesManagerDataSource>)dataSource
                        mainLookup:(_Nullable id<DEMainLookup>)mainLookup
                          delegate:(_Nullable id<DEPortValuesManagerDelegate>)delegate;

#pragma mark - Inputs

@property (nonatomic, assign) DEIdentifier currentCanvasState;

#pragma mark - Update state used internally for reading/writing values

- (void)updateWithCurrentContainer:(DEPatchContainer *)currentContainer;

#pragma mark - Updating Port Values

- (void)registerInitialValues:(nonnull NSDictionary<NSNumber *, DEValue *> *)portValues;

- (void)updateWithEngineUpdatedPorts:(DIdentifierDictionary<DEValue *> *)updatedPortValues
              portsWithRemovedValues:(NSArray<NSNumber *> *)portsWithRemovedValues
                   knownDynamicPorts:(NSMutableSet<NSNumber *> *)knownDynamicPorts;

// Updates the port values manager to contain the changed port values. These will be merged
// in with the current port values.
- (void)updateWithPortChangeValues:(nonnull NSDictionary<NSNumber *, DEValue *> *)portChangeValues
            portsWithRemovedValues:(nullable NSArray<NSNumber *> *)portsWithRemovedValues
                      registerUndo:(BOOL)registerUndo
                  breakConnections:(BOOL)breakConnections;

#pragma mark - Values

@property (nonatomic, readonly, copy) NSDictionary<NSNumber *, DEValue *> *portValues;

/*
 These are the port values which are set on ports statically. These should not include
 values from the engine or for output ports.
 */
@property (nonatomic, readonly) DIdentifierDictionary<DEValue *> *staticPortValues;

/*
 This is equivalent to looking up the value in portValues dictionary. It is preferred to doing
 that because it is more explicit about the drawbacks. Most cases should use
 -readValueForPort:ofPatch:component:
 */
- (nullable DEValue *)readValueForPortIgnoringDefaultsComponentsAndAttributes:(DEIdentifier)portId;

- (DEValue *)valueGetterPortValueForPort:(DEPortModel *)port;

- (void)excludeNotificationChangesOnPorts:(nullable NSSet<NSNumber *> *)ports;

#pragma mark - Observers

/**
 Add a new observer for a particular port value. The observer will be notified whenever the value changes

 @param observer The observer object to register for changed value callbacks
 @param portId The port identifier to observe
 */
- (void)addObserver:(id<DEPortValueObserver>)observer forPort:(DEIdentifier)portId;

/**
 Removes an entire observer, including ALL port value changes they had registered for

 @param observer The observer to remove
 */
- (void)removeObserver:(id<DEPortValueObserver>)observer;

/**
 Removes an observer for a specific port

 @param observer The observer to remove
 @param portId The port identifier of the port to stop observing
 */
- (void)removeObserver:(id<DEPortValueObserver>)observer forPort:(DEIdentifier)portId;

/**
 Helper to copy all observerations from fromObserver to toObserver.
 Useful if you have to make a copy of an object.

 @note This is added for deep copies of DELayerToPatchesState but this is a weird
 pattern, so consider removing it when/if that no longer needs this.

 @param fromObserver The observer to copy from.
 @param toObserver The observer to copy to.
 */
- (void)copyFromObserver:(id<DEPortValueObserver>)fromObserver toObserver:(id<DEPortValueObserver>)toObserver;

@end

#pragma mark - Port Value Observer

@protocol DEPortValueObserver <NSObject>
- (void)portValuesManager:(DEPortValuesManager *)manager
       didChangePortValue:(DEValue *)value
        forPortIdentifier:(DEIdentifier)portId;
@end

#pragma mark - DEPortValuesManagerDelegate

@protocol DEPortValuesManagerDelegate

/*
 This callback registers the port value to be sent to the engine and registered as an undo. This will only be called
 if the value is different from oldValue.
 */
- (void)portValuesManager:(DEPortValuesManager *)manager
              commitValue:(nullable DEValue *)value
                 toPortID:(DEIdentifier)portID
                 oldValue:(nullable DEValue *)oldValue
             registerUndo:(BOOL)registerUndo
         breakConnections:(BOOL)breakConnections
     editingPortComponent:(NSUInteger)editingPortComponent;

@end

NS_ASSUME_NONNULL_END
