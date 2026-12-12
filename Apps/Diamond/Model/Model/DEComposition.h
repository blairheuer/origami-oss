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

#import <unordered_set>

#import <Foundation/Foundation.h>

#import <Model/DComponentReferenceSourceUUID.h>
#import <Model/DEContainerType.h>
#import <Model/DEIdentifier.h>
#import <Model/DEPatchModel.h>
#import <Model/DETraverseContainerOptions.h>
#import <Model/DIdentifierMutableDictionary.h>
#import <Utils/DDefines.h>

@class DECanvasStateModel;
@class DEComponent;
@class DEExternalComponent;
@class DEPatchContainer;
@class DERoot;

NS_ASSUME_NONNULL_BEGIN

D_FINAL_CLASS
@interface DEComposition : NSObject <NSCopying>

@property (nonatomic, readonly, copy) DERoot *root;

/// UPDATED accessor for document components that is just a set.
@property (nonatomic, readonly, copy) NSSet<DEComponent *> *documentComponents;

/// LEGACY accessor for document components that is keyed by prototype.
@property (nonatomic, readonly, copy) NSDictionary<NSString *, DEComponent *> *legacyDocumentComponents
  __attribute__((deprecated("Use documentComponents instead.")));

/// UPDATED accessor for external components that is just a set.
@property (nonatomic, readonly, copy) NSSet<DEExternalComponent *> *externalComponents;

/// LEGACY accessor for external components that is keyed by prototype.
@property (nonatomic, readonly, copy) NSDictionary<NSString *, DEExternalComponent *> *legacyExternalComponents
  __attribute__((deprecated("Use externalComponents instead.")));

@property (nonatomic, readonly, copy) DComponentReferenceSourceUUID *componentSourceUUID;

/// Returns a set with all the document component identifiers.
@property (nonatomic, readonly, copy) NSSet<NSNumber *> *documentComponentIDs;

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithRoot:(DERoot *)root
    legacyDocumentComponents:(NSDictionary<NSString *, DEComponent *> *)legacyDocumentComponents
    legacyExternalComponents:(NSDictionary<NSString *, DEExternalComponent *> *)legacyExternalComponents
         componentSourceUUID:(DComponentReferenceSourceUUID *)componentSourceUUID NS_DESIGNATED_INITIALIZER;

+ (instancetype)compositionWithRoot:(DERoot *)root;

- (instancetype)compositionWithRoot:(DERoot *)root;

/**
 Creates a copy of this composition with the same root and externalComponents but replacing all components.
 Using the legacy document components dictionary.
 */
- (instancetype)compositionWithLegacyDocumentComponents:
  (NSDictionary<NSString *, DEComponent *> *)legacyDocumentComponents;

/**
 Ensures that the ordered list of components in root.editorData.documentComponentOrdering contains the right components (no extras and none missing).
 */
- (instancetype)compositionByFixingComponentOrderingInRoot;

/**
 Create a copy of this composition replacing all legacyExternalComponents
 */
- (instancetype)compositionWithLegacyExternalComponents:
  (NSDictionary<NSString *, DEExternalComponent *> *)legacyExternalComponents;

/// Create a copy of this composition replacing componentSourceUUID.
- (instancetype)compositionWithComponentSourceUUID:(DComponentReferenceSourceUUID *)componentSourceUUID;

/**
 Create a copy of this composition updating the name of specific patches
 */
- (instancetype)compositionUpdatedPatchesNames:(std::unordered_set<DEIdentifier>)patchesToUpdate
                                       newName:(NSString *)newName;

/// @returns Whether the identifier is the identifier of the root patch.
- (BOOL)isRoot:(DEIdentifier)identifier;

/// @returns all canvas states from the prototype and components.
- (NSArray<DECanvasStateModel *> *)canvasStates;

#pragma mark - Search

/**
 Finds a canvas state within the composition.

 @param stateId the identifier to look for.
 @return a canvas state model or nil if nothing was found.
 */
- (nullable DECanvasStateModel *)findCanvasState:(DEIdentifier)stateId;

/**
 Finds either a root or a component with a given patch identifier.

 @param containerId is a patch identifier to look for.
 @return a root or a component.
 */
- (nullable __kindof DEPatchContainer *)findContainer:(DEIdentifier)containerId;

/// Returns a document component that matches the given identifier if there's one.
/// @param documentComponentID an identifier to look for.
- (nullable DEComponent *)documentComponentWithID:(DEIdentifier)documentComponentID;

/**
 Retuns a document component with its static values and resources

 Document components stored in this DEComposition don't have their static values and resources, they
 live outside.

 This method returns the document component with the given prototype bundled with all of its static values
 and resources, which are provided as params.

 When calling this method, if all you have is a big dictionary with all the static values, you can ignore
 changedPortValues and portValuesToRemove. Simply pass the big dictionary in basePortValuesBeforeChanges.

 On the other hand, if you have a dictionary of values plus some added and removed values (e.g. after an upgrade
 or an edit to the base values), you can pass those too, instead of merging everything, which improved performance.

 @param prototype the prototype of the document component to find
 @param basePortValuesBeforeChanges the base dictionary of port values
 @param changedPortValues any changed port values you might have on top of basePortValuesBeforeChanges
 @param portValuesToRemove any removed port values you might have on top of basePortValuesBeforeChanges
 @param resourceFinder the means to get a DEResourceInfo given its id
 */
- (nullable DEComponentAndValues *)
  documentComponentAndValuesForPrototype:(NSString *)prototype
                       changedPortValues:(NSDictionary<NSNumber *, DEValue *> *)changedPortValues
                      portValuesToRemove:(nullable NSSet<NSNumber *> *)portValuesToRemove
             basePortValuesBeforeChanges:(DIdentifierDictionary<DEValue *> *)basePortValuesBeforeChanges
                         resourceHandler:(DEResourceInfo * (^)(DEIdentifier resourceId))resourceFinder;

/**
 Outputs the document and external components that are used (directly or transitively) by the component of the given component.

 @param component the component for which it collects dependencies
 @param outLocalDependencies outputs the subset of document components of this composition that are used by the component of the given prototype
 @param outExternalDependencies outputs the subset of cached external components of this composition that are used by the component of the given prototype
 */
- (void)collectDirectAndTransitiveDependenciesOfComponent:(DEComponent *)component
                                        localDependencies:(NSDictionary<NSString *, DEComponent *> *_Nullable *_Nonnull)
                                                            outLocalDependencies
                                     externalDependencies:
                                       (NSDictionary<NSString *, DEExternalComponent *> *_Nullable *_Nonnull)
                                         outExternalDependencies;

/**
 This is a convenience method that uses collectDirectAndTransitiveDependenciesOfComponent:localDependenciesexternalDependencies: by looking the component
 in the composition with a given prototype.

 @param prototype the prototype of the component for which it collects dependencies
 @param outLocalDependencies outputs the subset of document components of this composition that are used by the component of the given prototype
 @param outExternalDependencies outputs the subset of cached external components of this composition that are used by the component of the given prototype
 */
- (void)collectDirectAndTransitiveDependenciesOfComponentWithPrototype:(NSString *)prototype
                                                     localDependencies:
                                                       (NSDictionary<NSString *, DEComponent *> *_Nullable *_Nonnull)
                                                         outLocalDependencies
                                                  externalDependencies:(NSDictionary<NSString *, DEExternalComponent *>
                                                                          *_Nullable *_Nonnull)outExternalDependencies;

/**
 Returns the proposed name of a component.

 @param selection an array of the selected patches
 @param containerId the scope of the selection
 @return the proposed name of a component with the given selection, can be nil if nothing can be determined.
*/
- (nullable NSString *)proposedComponentNameWithSelection:(NSArray<NSNumber *> *)selection
                                              onContainer:(DEIdentifier)containerId;

/// Returns the external component with the given prototype, if it exists.
- (nullable DEExternalComponent *)externalComponentWithPrototype:(NSString *)prototype;

/// Returns the external component with the given component reference, if it exists.
/// Note that this only uses the main and source in the component reference when looking up
/// because you can only have one version directly in your prototype (multiple versions
/// can be dependencies) and you might be looking up a match for another version.
- (nullable DEExternalComponent *)externalComponentWithSameMainComponentReference:
  (DComponentReference *)componentReference;

/// Returns the external component with the given identifier.
- (nullable DEExternalComponent *)externalComponentWithID:(DEIdentifier)externalComponentID;

/// Returns the document component with the given prototype if it exists, nil otherwise.
- (nullable DEComponent *)documentComponentWithPrototype:(NSString *)prototype;

/// Returns whether this composition contains a document component with the given prototype
- (BOOL)hasDocumentComponentWithPrototype:(NSString *)prototype;

/// Returns whether the given name is taken by an existing document component of the given type in this composition
- (BOOL)componentNameIsAvailable:(NSString *)name patchType:(DEPatchType)patchType;

/// Traverses all instances in the composition.
/// @param options a bitmask of options to determine which main group of containers are part of the traversal (root, document components, external components).
/// @param traverseBlock a block that is called multiple times for each instance and comes with its container.
- (void)traverseAllInstances:(DETraverseContainerOptions)options
               traverseBlock:(void(NS_NOESCAPE ^)(DEPatchContainer *container,
                                                  DEPatchInstance *instance,
                                                  DEContainerType containerType))traverseBlock;

/// Returns YES if 'component' is a dependency on 'depComponent'.
/// This method is used mainly to prevent inserting a component onto itself or another component that would create a circular dependency.
- (BOOL)component:(DEComponent *)component hasDependencyOnComponent:(DEComponent *)depComponent;

/// Returns all document and cached external components in dependency order, such that
/// ones later in the array only depend on components earlier in the array.
- (NSArray<NSString *> *)componentPrototypesInDependencyOrder;

/// Returns the number of instances keyed by each main component prototype.
- (NSDictionary<NSString *, NSNumber *> *)countInstancesOfMainComponents:(NSSet<DEComponent *> *)components;

/// Returns external components which have instances.
- (NSDictionary<NSString *, DEExternalComponent *> *)externalComponentsWithInstances;

/// Returns the main component for the virtual sublayer for a given component prototype, if one exists.
- (nullable DEComponent *)virtualSublayerMainForComponentPrototype:(NSString *)prototype;

@end

NS_ASSUME_NONNULL_END
