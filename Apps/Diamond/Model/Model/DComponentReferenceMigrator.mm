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

#import "DComponentReferenceMigrator.h"

#import <DEReportObjC/DEReportObjC.h>
#import <Model/DComponentReference+CustomSources.h>
#import <Model/DComponentReference+Mutations.h>
#import <Model/DComponentReference+Utils.h>
#import <Model/DEComponentAndValues+Utils.h>
#import <Model/DEComposition.h>
#import <Model/DEPatchEditorData.h>
#import <Model/DEPatchEditorData+Mutations.h>
#import <Model/DEPatchGraph.h>
#import <Model/DEPatchModel+Classifications.h>
#import <Model/DEPatchModel+Mutations.h>
#import <DiamondPreferences/DEPreferences.h>
#import <Utils/DESafeAccess.h>
#import <Utils/DPair.h>
#import <Utils/NSDictionary+DAdditions.h>
#import <Utils/NSError+DEAdditions.h>

NS_ASSUME_NONNULL_BEGIN

/// Map of prototypes to their corresponding component reference. This is used to store
/// the mapping that will be used to update all component instances with a given prototype
/// to also have the component reference. This is used either to (1) replace all the cached
/// external components in the root or document components or (2) replace all the instances
/// in an external component (but not recursively).
typedef NSMutableDictionary<NSString *, DComponentReference *> DComponentReferenceForPrototype;

/// Pair of a component reference and an external component. This is used in the map below
/// to represent the component reference that is to be used with the specific version of
/// the external component that it is pair with. See below for more information.
typedef DPair<DComponentReference *, DEExternalComponent *> DComponentReferenceExternalComponentPair;

/// Map of prototypes to pairs of all the external components found for that prototype, but
/// with a pair for each version of the external component and the component reference that
/// should be used for that version. This is used when processing cached external components
/// and their recursive dependencies so that we can use the same VersionUUID for each that
/// actually refer to the same version (because external components can keep their different
/// versions of other external components as dependencies). One of these maps is used across an
/// entire migration to make sure that we reuse the same component refernece as much as possible.
typedef NSMutableDictionary<NSString *, NSMutableSet<DComponentReferenceExternalComponentPair *> *>
  DComponentReferenceVersionsForPrototype;

#pragma mark - DComponentReferenceMigrator

@implementation DComponentReferenceMigrator {
  DEComposition *_composition;
  DComponentReferenceVersionsForPrototype *_versionsForPrototype;
}

+ (instancetype)newWithComposition:(DEComposition *)composition
{
  return [[self.class alloc] initWithComposition:composition];
}

- (instancetype)initWithComposition:(DEComposition *)composition
{
  self = [super init];
  if (self) {
    self->_composition = composition;
    self->_versionsForPrototype = [DComponentReferenceVersionsForPrototype new];

    [self _trackAllExternalComponentsInComposition];
  }
  return self;
}

static __kindof DEPatchContainer *
_migrateContainer(__kindof DEPatchContainer *const container,
                  DComponentReferenceForPrototype *const componentReferenceForPrototype)
{
  NSMutableDictionary<NSNumber *, __kindof DEPatchInstance *> *const updates = [NSMutableDictionary new];
  for (DEPatchInstance *const instance in container.patchGraph.patches) {
    auto *updatedInstance = instance;

    // Update component reference on instance, if necessary.
    if (auto *const componentReference = componentReferenceForPrototype[updatedInstance.prototype];
        componentReference != nil && !componentReference.isEmpty &&
        ![componentReference isEqual:updatedInstance.componentReference]) {
      DECReportMustFixIfNot(updatedInstance.componentReference.isEmpty,
                            @"Migrating document component instance component reference, but it wasn't empty.");
      updatedInstance = [updatedInstance modelWithComponentReference:componentReference];
    }

    // Update unlinked component reference in editor data on instance, if necessary.
    if (NSString *const unlinkedPrototype = updatedInstance.editorData.unlinkedPrototype; unlinkedPrototype.length) {
      if (auto *const unlinkedComponentReference = componentReferenceForPrototype[unlinkedPrototype];
          unlinkedComponentReference != nil && !unlinkedComponentReference.isEmpty &&
          ![unlinkedComponentReference isEqual:updatedInstance.editorData.unlinkedComponentReferences.firstObject]) {
        updatedInstance =
          [updatedInstance modelByApplyingEditorData:[updatedInstance.editorData
                                                       withUnlinkedComponentReference:unlinkedComponentReference]];
      }
    }

    if (updatedInstance != instance) {
      updates[@(updatedInstance.identifier)] = updatedInstance;
    }
  }
  return updates.count ? [container modelWithUpdates:updates] : container;
}

/// Tracks all external components and their recursive dependencies so that if we encounter any equal
/// components, we can find the corresponding component reference to use for them. This is called at
/// the start so that if anything in the composition already has a component reference, we will use it.
- (void)_trackAllExternalComponentsInComposition
{
  for (DEExternalComponent *const externalComponent in _composition.externalComponents) {
    // Track this external component.
    [self _processExternalComponent:externalComponent shouldGenerate:NO shouldTrack:YES];
    [externalComponent enumerateAllDirectAndTransitiveDependencies:^DEExternalComponentDependencyTraversalNext(
                         DEExternalComponent *_Nonnull dep) {
      // Track all recursive dependecy external components.
      [self _processExternalComponent:dep shouldGenerate:NO shouldTrack:YES];
      return DEExternalComponentDependencyTraversalKeepTraversing;
    }];
  }
}

+ (DEExternalComponent *)externalComponentWithoutComponentReferencesRecursively:(DEExternalComponent *)externalComponent
{
  auto *const emptyReference = [DComponentReference emptyForComparingComponentsWithoutReferences];

  __block BOOL anyChanges = NO;
  auto *container = externalComponent.container;
  auto *directDependencies = externalComponent.directDependencies;

  // Remove the component reference on this component if it is not empty.
  if (!container.component.componentReference.isEmpty) {
    container = [container withUpdatedMain:[container.component modelWithComponentReference:emptyReference]];
    anyChanges = YES;
  }

  // Remove
  {
    NSMutableDictionary<NSNumber *, __kindof DEPatchInstance *> *const updates = [NSMutableDictionary new];
    for (DEPatchInstance *const instance in container.component.patchGraph.patches) {
      auto *updatedInstance = instance;

      // Remove component reference on instance, if necessary.
      if (!updatedInstance.componentReference.isEmpty) {
        updatedInstance = [updatedInstance modelWithComponentReference:emptyReference];
      }

      // Remove unlinked component reference in editor data on instance, if necessary.
      if (NSString *const unlinkedPrototype = updatedInstance.editorData.unlinkedPrototype; unlinkedPrototype.length) {
        if (updatedInstance.editorData.unlinkedComponentReferences.count) {
          updatedInstance = [updatedInstance modelByApplyingEditorData:[[updatedInstance.editorData withUnlinkedCleared]
                                                                         withUnlinkedPrototype:unlinkedPrototype]];
        }
      }

      if (updatedInstance != instance) {
        updates[@(updatedInstance.identifier)] = updatedInstance;
      }
    }
    if (updates.count) {
      container = [container withUpdatedMain:[container.component modelWithUpdates:updates]];
      anyChanges = YES;
    }
  }

  // Recurse on all direct dependencies.
  directDependencies = [directDependencies mapObjects:^id _Nullable(NSString *_Nonnull prototype,
                                                                    DEExternalComponent *_Nonnull directDependency,
                                                                    BOOL *_Nonnull stop) {
    auto *const updatedDirectDependency =
      [self externalComponentWithoutComponentReferencesRecursively:directDependency];
    if (directDependency != updatedDirectDependency) {
      directDependency = updatedDirectDependency;
      anyChanges = YES;
    }
    return directDependency;
  }];

  // Return as-is if we didn't change this component or any direct dependencies.
  if (!anyChanges) {
    return externalComponent;
  }

  // Return the updated component.
  return [[DEExternalComponent alloc] initWithContainer:container directDependencies:directDependencies];
}

/// Tracks the external component (that is, tracks the mapping of the external component to component
/// reference) and returns the component reference to use for this external component.
/// If one is already set, it will return that, but record this external component to return that same
/// component reference for equal external components that come later.
/// If one is not already set, it will generate one and record this external component to return that same
/// component reference for equal external components that come later.
/// If one is not already set and a non-equal external component with the same prototype has already been
/// processed, this will make sure to use the same MainUUID in the generated component reference.
- (DComponentReference *)_trackExternalComponentAndReturnComponentReference:(DEExternalComponent *)externalComponent
{
  return [self _processExternalComponent:externalComponent shouldGenerate:YES shouldTrack:YES];
}

- (nullable DComponentReference *)componentReferenceForTrackedExternalComponent:(DEExternalComponent *)externalComponent
{
  return [self _processExternalComponent:externalComponent shouldGenerate:NO shouldTrack:NO];
}

- (nullable DComponentReference *)_processExternalComponent:(DEExternalComponent *)externalComponent
                                             shouldGenerate:(BOOL)shouldGenerate
                                                shouldTrack:(BOOL)shouldTrack
{
  auto *const currentComponentReference = externalComponent.component.componentReference;
  auto *const prototype = externalComponent.component.prototype;
  auto *const versions =
    _versionsForPrototype[prototype] ?: [NSMutableSet<DComponentReferenceExternalComponentPair *> new];

  // Remove all component references so that comparison will be component reference agnostic.
  externalComponent = [self.class externalComponentWithoutComponentReferencesRecursively:externalComponent];

  // First, see if we have a component reference for this same version and reuse that if we do.
  for (DComponentReferenceExternalComponentPair *const pair in versions.allObjects) {
    if ([pair.second isEqual:externalComponent]) {
      return pair.first;
    }
  }

  // If we are not tracking and didn't find one, then just return nil here.
  if (!shouldTrack) {
    return nil;
  }

  // We haven't seen this before, so determine component reference.
  DComponentReference *componentReference = nil;
  if (currentComponentReference.isExternalComponent) {
    // The external component already has an external component reference, so keep it.
    componentReference = currentComponentReference;
  } else if (shouldGenerate) {
    DECReportMustFixIf(
      !currentComponentReference.isEmpty,
      @"Current external component main component reference (%@) is not a valid external component reference, so will generate a new one.",
      currentComponentReference);

    // The external component does not have an external component reference, so generate one.
    // If there is a similar version, then we will borrow some items from it.
    auto *const similarComponentReference = versions.count ? versions.anyObject.first : nil;

    // If we have a similar component reference, then use the same sourceUUID.
    // Otherwise, if this is a data kit patch, then use the data kit source.
    // Otherwise, use the migrated sourceUUID to indicate that we migrated this.
    DComponentReferenceSourceUUID *const sourceUUID = similarComponentReference
      ? similarComponentReference.sourceUUID
      : DComponentReferenceMigratedExternalComponentSourceUUID();

    // If we have any other versions of this component, then use the same mainUUID.
    // Otherwise, we will generate a new mainUUID.
    DComponentReferenceMainUUID *const mainUUID =
      similarComponentReference ? similarComponentReference.mainUUID : [DComponentReferenceMainUUID generate];

    // Always generate a new versionUUID.
    DComponentReferenceVersionUUID *const versionUUID = [DComponentReferenceVersionUUID generate];

    // Put together the component reference and be sure to include the prototype as the
    // legacy prototype so that we know this came from a migration.
    componentReference = [[DComponentReference alloc] initWithMainUUID:mainUUID
                                                            sourceUUID:sourceUUID
                                                           versionUUID:versionUUID
                                                       legacyPrototype:prototype];
  }

  // Store the pair of this new component reference for this external component, so we will
  // use the same component reference if we encounter this external component again.
  if (componentReference) {
    [versions addObject:[DComponentReferenceExternalComponentPair newWithFirst:componentReference
                                                                        second:externalComponent]];
    _versionsForPrototype[prototype] = versions;
  }

  return componentReference;
}

/// Helper to ensure that the external component has a valid component reference.
/// Returns either the current external component if no change needed of the updated external component.
- (DEExternalComponent *)_ensureExternalComponentHasComponentReference:(DEExternalComponent *const)externalComponent
{
  auto *const componentReference = [self _trackExternalComponentAndReturnComponentReference:externalComponent];
  if (!componentReference.isExternalComponent) {
    DECReportMustFix(
      @"External component main component reference not migrated because unable to determine valid external component main component reference.");
    return externalComponent;
  } else if ([componentReference isEqual:externalComponent.component.componentReference]) {
    // Component reference unchanged, so just return as is.
    return externalComponent;
  }

  // Update external component to include the component reference.
  return [externalComponent externalComponentWithComponentReference:componentReference];
}

- (DEExternalComponent *)migrateExternalComponentRecursively:(DEExternalComponent *)externalComponent
{
  auto *const componentReferenceForPrototype = [DComponentReferenceForPrototype new];

  // Update the component reference on this external component.
  externalComponent = [self _ensureExternalComponentHasComponentReference:externalComponent];

  // Recurse on all the direct dependencies
  if (externalComponent.directDependencies.count) {
    __block BOOL anyChangesToDirectDependencies = NO;
    auto *const updatedDirectDependencies = [externalComponent.directDependencies
      mapObjects:^id _Nullable(
        NSString *_Nonnull prototype, DEExternalComponent *_Nonnull directDependency, BOOL *_Nonnull stop) {
        // Recurse to update inside this direct dependency and its recursive direct dependency.
        auto *const updatedDirectDependency = [self migrateExternalComponentRecursively:directDependency];
        if (directDependency != updatedDirectDependency) {
          directDependency = updatedDirectDependency;
          anyChangesToDirectDependencies = YES;
        }

        // Create a map regardless of whether we just updated the direct dependency, so we will update all instances.
        componentReferenceForPrototype[directDependency.prototype] = directDependency.component.componentReference;

        return directDependency;
      }];
    if (anyChangesToDirectDependencies) {
      externalComponent = [[DEExternalComponent alloc] initWithContainer:externalComponent.container
                                                      directDependencies:updatedDirectDependencies];
    }
  }

  // Make sure that all the instances for the direct dependencies are migrated in this container.
  if (componentReferenceForPrototype.count) {
    // Update component instances in this external component.
    auto *const originalComponent = externalComponent.component;
    auto *const updatedComponent = _migrateContainer(originalComponent, componentReferenceForPrototype);
    if (originalComponent != updatedComponent) {
      externalComponent =
        [[DEExternalComponent alloc] initWithContainer:[externalComponent.container withUpdatedMain:updatedComponent]
                                    directDependencies:externalComponent.directDependencies];
    }
  }

  return externalComponent;
}

- (DEComposition *)migratedComposition
{
  auto *updatedRoot = _composition.root;
  auto *updatedComponents = _composition.legacyDocumentComponents;
  auto *updatedExternalComponents = _composition.legacyExternalComponents;

  auto *const componentReferenceForPrototype = [DComponentReferenceForPrototype new];

  // Update external component mains.
  __block BOOL anyChangesToExternalComponentMains = NO;
  updatedExternalComponents = [updatedExternalComponents
    mapObjects:^id _Nullable(
      NSString *_Nonnull prototype, DEExternalComponent *_Nonnull externalComponent, BOOL *_Nonnull stop) {
      // Update external component to have component reference and update direct dependencies recursively.
      auto *const updatedExternalComponent = [self migrateExternalComponentRecursively:externalComponent];
      if (updatedExternalComponent != externalComponent) {
        externalComponent = updatedExternalComponent;
        anyChangesToExternalComponentMains = YES;
      }
      // Create a map regardless of whether we just updated the main, so we will update all instances.
      componentReferenceForPrototype[prototype] = externalComponent.component.componentReference;
      return externalComponent;
    }];

  // Update document component mains.
  __block BOOL anyChangesToDocumentComponentMains = NO;
  updatedComponents = [updatedComponents mapObjects:^id _Nullable(NSString *_Nonnull prototype,
                                                                  DEComponent *_Nonnull component,
                                                                  BOOL *_Nonnull stop) {
    if (component.componentReference.isEmpty) {
      component =
        [component modelWithComponentReference:[DComponentReference componentReferenceForNewDocumentComponentMain]];
      anyChangesToDocumentComponentMains = YES;
    } else if (!component.componentReference.isDocumentComponentMain) {
      DECReportMustFix(
        @"Document component main component reference not migrated because it already had a non-document component main component reference.");
    }
    // Create a map regardless of whether we just updated the main, so we will update all instances.
    componentReferenceForPrototype[prototype] = [component.componentReference componentReferenceForInstanceOfMain];
    return component;
  }];

  // Update document and external component instances in root and document component mains.
  if (componentReferenceForPrototype.count) {
    // Component mains updated, so make sure to update all the instances that correspond to them.

    // Update component instances in root.
    updatedRoot = _migrateContainer(updatedRoot, componentReferenceForPrototype);

    // Update component instances in document components (and store updated document component mains).
    updatedComponents = [updatedComponents
      mapObjects:^id _Nullable(NSString *_Nonnull prototype, DEComponent *_Nonnull component, BOOL *_Nonnull stop) {
        auto *const updatedComponent = _migrateContainer(component, componentReferenceForPrototype);
        if (updatedComponent != component) {
          anyChangesToDocumentComponentMains = YES;
        }
        return updatedComponent;
      }];
  }

  auto *updatedComposition = _composition;
  if (_composition.root != updatedRoot) {
    updatedComposition = [updatedComposition compositionWithRoot:updatedRoot];
  }
  if (anyChangesToDocumentComponentMains) {
    updatedComposition = [updatedComposition compositionWithLegacyDocumentComponents:updatedComponents];
  }
  if (anyChangesToExternalComponentMains) {
    updatedComposition = [updatedComposition compositionWithLegacyExternalComponents:updatedExternalComponents];
  }
  return updatedComposition;
}

+ (BOOL)anyExternalComponentsNeedMigrationRecursively:(NSArray<DEExternalComponent *> *)externalComponents
{
  // Check each external component and direct dependencies recursively to see if anything needs migration.
  for (DEExternalComponent *const externalComponent in externalComponents) {
    if (!externalComponent.component.componentReference.isExternalComponent ||
        [DComponentReferenceMigrator
          anyExternalComponentsNeedMigrationRecursively:externalComponent.directDependencies.allValues]) {
      return YES;
    }
  }
  return NO;
}

@end

#pragma mark - DComponentReferenceValidator

NSString *const DComponentReferenceValidatorErrorDomain = @"DComponentReferenceValidatorErrorDomain";
static NSError *makeError(NSString *const localizedDescription)
{
  return [NSError errorWithDomain:DComponentReferenceValidatorErrorDomain code:0 description:localizedDescription];
}

static BOOL _validateContainer(__kindof DEPatchContainer *const container,
                               NSSet<DComponentReference *> *const validDocumentComponentInstances,
                               NSSet<DComponentReference *> *const validExternalComponentInstances,
                               NSError *_Nullable __autoreleasing *_Nullable outError)
{
  for (DEPatchInstance *const patchInstance in container.patchGraph.patches) {
    if (auto *const asComponentInstance = DESafeCastToClass(patchInstance, DEComponentInstance)) {
      if (asComponentInstance.componentReference.isDocumentComponentInstance) {
        // Has a document component instance. Confirm this refers to a known main.
        if (![validDocumentComponentInstances containsObject:asComponentInstance.componentReference]) {
          DESetErrorPointer(
            outError,
            makeError(
              @"Document component instance component reference does not refer to a known document component main."));
          return NO;
        }
      } else if (asComponentInstance.componentReference.isExternalComponent) {
        // Has an external component instance. Confirm this reference to a known external main.
        if (![validExternalComponentInstances containsObject:asComponentInstance.componentReference]) {
          DESetErrorPointer(
            outError,
            makeError(
              @"External component instance component reference does not refer to a known external component main."));
          return NO;
        }
      } else {
        DESetErrorPointer(outError, makeError(@"Component instance does not have a valid component reference."));
        return NO;
      }
      // Unlinked component references can be missing if the thing it was unlinked from
      // no longer exists to refer to it, so these will not be errors. But if we were
      // able to generate one, we will confirm that it refers to a valid main that we know.
      if (auto *const unlinkedPrototype = asComponentInstance.editorData.unlinkedPrototype; unlinkedPrototype.length) {
        if (auto *const unlinkedComponentReference =
              asComponentInstance.editorData.unlinkedComponentReferences.firstObject;
            unlinkedComponentReference && !unlinkedComponentReference.isEmpty) {
          // Has an unlinked document component. Confirm this refers to a known main.
          if (![validDocumentComponentInstances containsObject:unlinkedComponentReference] &&
              ![validExternalComponentInstances containsObject:unlinkedComponentReference]) {
            DECReportMustFix(@"Component instance has an unlinked document component, but that main cannot be found.");
          }
        }
      }
    } else if (auto *const asBuiltinInstance = DESafeCastToClass(patchInstance, DEBuiltinInstance)) {
      // Nothing to do for builtin instances.
    } else {
      DECReportMustFix(@"Patch instance was neither a component or a builtin instance. Unexpected behavior.");
    }
  }
  return YES;
}

static BOOL _validateExternalComponents(NSDictionary<NSString *, DEExternalComponent *> *const externalComponents,
                                        NSSet<DComponentReference *> **outValidExternalComponentInstances,
                                        NSError *_Nullable __autoreleasing *_Nullable outError)
{
  if (externalComponents.count == 0) {
    return YES;
  }

  __block NSError *error = nil;

  NSMutableSet<DComponentReference *> *const validExternalComponentInstances = [NSMutableSet new];

  // Validate external component mains.
  [externalComponents enumerateKeysAndObjectsUsingBlock:^(NSString *_Nonnull prototype,
                                                          DEExternalComponent *_Nonnull externalComponent,
                                                          BOOL *_Nonnull stop) {
    if (!externalComponent.component.componentReference.isExternalComponent) {
      error = makeError(@"External component main did not have valid component reference.");
      *stop = YES;
      return;
    }

    auto *const componentReferenceForInstances =
      [externalComponent.component.componentReference componentReferenceForInstanceOfMain];
    if ([validExternalComponentInstances containsObject:componentReferenceForInstances]) {
      error = makeError(@"External component main had same component reference as another.");
      *stop = YES;
      return;
    }
    [validExternalComponentInstances addObject:componentReferenceForInstances];

    // Recurse on direct dependencies.
    NSSet<DComponentReference *> *validExternalComponentInstancesRecursive = [NSSet set];
    if (!_validateExternalComponents(
          externalComponent.directDependencies, &validExternalComponentInstancesRecursive, &error)) {
      *stop = YES;
      return;
    }

    // Validate this external component with the direct depenency container (instances inside).
    // This cannot have any document components, so pass an empty set there.
    if (!_validateContainer(
          externalComponent.component, [NSSet new], validExternalComponentInstancesRecursive, &error)) {
      *stop = YES;
      return;
    }
  }];

  // If the caller wants to get back the valid component instances, then pass it back.
  if (outValidExternalComponentInstances) {
    *outValidExternalComponentInstances = [validExternalComponentInstances copy];
  }

  if (error) {
    DESetErrorPointer(outError, error);
    return NO;
  }

  return YES;
}

@implementation DComponentReferenceValidator

+ (BOOL)validateComposition:(DEComposition *)composition
                  withError:(NSError *_Nullable __autoreleasing *_Nullable)outError
{
  __block NSError *error = nil;

  // Set of valid component references for document instances. Will be populated when checking
  // document component mains based on their component references.
  NSMutableSet<DComponentReference *> *const validDocumentComponentInstances = [NSMutableSet new];

  // Set of valid component references for external component instances. Will be populated when checking
  // the cached external components and passed back from the helper method.
  NSSet<DComponentReference *> *validExternalComponentInstances = [NSSet set];

  // Validate external component mains. This will recurse on direct dependencies and return the valid instance
  // component references for the cached external components (not recursively) so we can validate them in the
  // root and document components.
  if (!_validateExternalComponents(composition.legacyExternalComponents, &validExternalComponentInstances, &error)) {
    DESetErrorPointer(outError, error);
    return NO;
  }

  // Validate document component mains.
  for (DEComponent *const component in composition.documentComponents) {
    if (!component.componentReference.isDocumentComponentMain) {
      error = makeError(@"Document component main did not have valid component reference.");
      break;
    }

    auto *const componentReferenceForInstances = [component.componentReference componentReferenceForInstanceOfMain];
    if ([validDocumentComponentInstances containsObject:componentReferenceForInstances]) {
      error = makeError(@"Another document component main has the same component reference.");
      break;
    }
    [validDocumentComponentInstances addObject:componentReferenceForInstances];
  }
  if (error) {
    DESetErrorPointer(outError, error);
    return NO;
  }

  // Validate root container (instances inside).
  NSError *validateRootError = nil;
  if (!_validateContainer(
        composition.root, validDocumentComponentInstances, validExternalComponentInstances, &validateRootError)) {
    DESetErrorPointer(outError, validateRootError);
    return NO;
  }

  // Validate document component container (instances inside).
  for (DEComponent *const component in composition.documentComponents) {
    if (!_validateContainer(component, validDocumentComponentInstances, validExternalComponentInstances, &error)) {
      break;
    }
  }
  if (error) {
    DESetErrorPointer(outError, error);
    return NO;
  }

  return YES;
}

+ (BOOL)validateComposition:(DEComposition *)composition
{
  return [self validateComposition:composition withError:nil];
}

@end

NS_ASSUME_NONNULL_END
