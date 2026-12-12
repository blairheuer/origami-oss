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

#import "DEModelControllerForcedMigrations.h"

#import <CoreGraphics/CoreGraphics.h>

#import <DEReportObjC/DEReportObjC.h>
#import <EngineTypeAdapter/objc_interop.h>
#import <Log/DLog.h>
#import <Model/DComponentReference+Prototype.h>
#import <Model/DComponentReference+Utils.h>
#import <Model/DComponentReferenceMigrator.h>
#import <Model/DEBuiltinMainLookup.h>
#import <Model/DECanvasEditorData+Utils.h>
#import <Model/DECommonPatches.h>
#import <Model/DECommonPorts.h>
#import <Model/DEComponentAndValues+Unlinking.h>
#import <Model/DEComponentAndValues+Utils.h>
#import <Model/DEComponentUpgradeResult.h>
#import <Model/DEComponentUpgradeUtils.h>
#import <Model/DEComposition.h>
#import <Model/DECompositionUpgradeResult.h>
#import <Model/DEFileMetadata+Utils.h>
#import <Model/DELayer.h>
#import <Model/DELayerHierarchy.h>
#import <Model/DEMigrationsMainLookup.h>
#import <Model/DEModelUpgradeUtils.h>
#import <Model/DEPatchAndValuesModel.h>
#import <Model/DEPatchContainer+Upgrade.h>
#import <Model/DEPatchContainerValidator.h>
#import <Model/DEPatchEditorData+Mutations.h>
#import <Model/DEPatchModel+Classifications.h>
#import <Model/DEPatchModel+Mutations.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEPatchModel+Utils.h>
#import <Model/DEPatchUpgradeUtils.h>
#import <Model/DEPortModel.h>
#import <Model/DEPortModel+Mutations.h>
#import <Model/DEValue.h>
#import <Model/DEVirtualPortSyncer.h>
#import <Model/NSNumber+DEIdentifier.h>
#import <DiamondPreferences/DEPreferences.h>
#import <Utils/DESafeAccess.h>
#import <Utils/NSArray+DAdditions.h>
#import <Utils/NSDictionary+DAdditions.h>
#import <Utils/NSError+DEAdditions.h>
#import <Utils/NSSet+DAdditions.h>
#import <diamond/foundation/defs.h>
#import <diamond/foundation/layer_defaults.h>

NS_ASSUME_NONNULL_BEGIN

@interface DEExternalComponent (ReplacePrototypes)
- (instancetype)externalComponentByReplacingPrototypes:(DPrototypeReplacementDictionary *)prototypeReplacements
                                   componentReferences:
                                     (DComponentReferenceReplacementDictionary *)componentReferenceReplacements;
@end

@implementation DEExternalComponent (ReplacePrototypes)

- (instancetype)externalComponentByReplacingPrototypes:(DPrototypeReplacementDictionary *)prototypeReplacements
                                   componentReferences:
                                     (DComponentReferenceReplacementDictionary *)componentReferenceReplacements
{
  DEComponentAndValues *updatedMain = [self.container
    withUpdatedMain:[self.container.component containerByReplacingPrototypes:prototypeReplacements
                                                         componentReferences:componentReferenceReplacements]];

  NSMutableDictionary<NSString *, DEExternalComponent *> *updatedDirectDependencies = [NSMutableDictionary dictionary];
  for (DEExternalComponent *dep in self.directDependencies.objectEnumerator) {
    NSString *const prototype = prototypeReplacements[dep.prototype] ?: dep.prototype;
    updatedDirectDependencies[prototype] = [dep externalComponentByReplacingPrototypes:prototypeReplacements
                                                                   componentReferences:componentReferenceReplacements];
  }

  return [[DEExternalComponent alloc] initWithContainer:updatedMain directDependencies:updatedDirectDependencies];
}

@end

static void _getStaticValuesAndResourcesForContainer(DEPatchContainer *container,
                                                     DIdentifierDictionary<DEValue *> *allStaticValues,
                                                     DIdentifierDictionary<DEResourceInfo *> *allStaticResources,
                                                     DIdentifierDictionary<DEValue *> **outStaticValuesForContainer,
                                                     DIdentifierDictionary<DEResourceInfo *> **outResourcesForContainer)
{
  if (!outStaticValuesForContainer || !outResourcesForContainer) {
    DECReportMustFix(@"you need to pass a pointer to each");
    return;
  }
  // now let's split values and resources by container id, cause that's how we surface them
  NSSet<NSNumber *> *resourceValues = nil;
  *outStaticValuesForContainer =
    findAllStaticValues_DO_NOT_USE(container, @ {}, nil, allStaticValues, nil, &resourceValues);

  *outResourcesForContainer = [DIdentifierDictionary
    newUsingTemporaryMutableDictionary:^(DIdentifierMutableDictionary *_Nonnull scopedMutableDict) {
      for (NSNumber *resourceValue in resourceValues) {
        DEIdentifier resourceOpaque = resourceValue.deIdentifierValue;
        if (resourceOpaque) {
          scopedMutableDict[resourceOpaque] = allStaticResources[resourceOpaque];
        }
      }
    }];
}

#pragma mark - FixInconsitentVirtualSublayerComponent

#if ORIGAMI_TARGET_STUDIO

static NSDictionary<NSString *, DEComponent *> *_fixMissingVirtualComponent(DEComponent *const component,
                                                                            DELayer *const containerLayer)
{
  NSMutableDictionary<NSString *, DEComponent *> *updatedComponents = [NSMutableDictionary dictionary];

  DEComponent *virtualSublayerComponent = [DEComponent virtualSublayerComponent];

  auto virtualSublayerLibraryInstance = [virtualSublayerComponent newInstanceWithIdentifier:DEIdentifierCreate()];

  auto newComponent = [component modelByAddingPatch:virtualSublayerLibraryInstance
                                           toParent:containerLayer
                                    selectedPatches:@[]
                                     mutationSource:DEMutationSourceUnknown
                                         mainLookup:nil];

  updatedComponents[newComponent.prototype] = newComponent;
  updatedComponents[virtualSublayerComponent.prototype] = virtualSublayerComponent;
  return updatedComponents.copy;
}

static NSDictionary<NSString *, DEComponent *> *_createNewVirtualSublayer(DEComponent *const component,
                                                                          DEMigrationsMainLookup *const mainLookup)
{
  NSMutableDictionary<NSString *, DEComponent *> *updatedComponents = [NSMutableDictionary dictionary];
  DEComponentInstance *sublayerInstance = DESafeCastToClass([component findVirtualSublayer], DEComponentInstance);
  if (sublayerInstance == nil) {
    return @ {};
  }

  auto oldVirtualSublayerComponent = [mainLookup componentAndValuesForInstance:sublayerInstance];
  auto oldComponent = [mainLookup documentComponentAndValuesForPrototype:component.prototype];

  auto unlinkedVirtualSublayer = [oldVirtualSublayerComponent copyForUnlinkingWithName:nil];

  auto newComponent =
    [oldComponent upgradeAllComponentInstancesOfMain:unlinkedVirtualSublayer.originalComponent
                                              toMain:unlinkedVirtualSublayer.unlinkedComponent
                     portMappingFromOldMainToNewMain:unlinkedVirtualSublayer.identifierMapFromPreviousMainToNewMain
                                          mainLookup:mainLookup];

  updatedComponents[newComponent.prototype] = newComponent.component;
  updatedComponents[unlinkedVirtualSublayer.unlinkedComponent.prototype] =
    unlinkedVirtualSublayer.unlinkedComponent.component;

  return updatedComponents.copy;
}

#endif

static DEComposition *DEFixInconsistentVirtualSublayers(DEComposition *const composition,
                                                        DIdentifierDictionary<DEValue *> *baseStaticValues,
                                                        DIdentifierDictionary<DEResourceInfo *> *resources,
                                                        const NSUInteger fileVersion,
                                                        BOOL *didChange)
{
#if ORIGAMI_TARGET_STUDIO
  // We only want to run this migration on Prototype files because the changes made in here don't make sense on a component.
  // and the changes also need to be persisted (which we can only do on a Prototype) as they are not idempotent
  // because of that we also only want to run this migration on Studio and not on viewer.
  // TODO: Find a better way to determine this is not running on a component from a library
  if (![composition.root.name isEqualToString:@"root"]) {
    return composition;
  }

  NSMutableSet<NSString *> *virtualSublayersComponentsSet = [NSMutableSet set];
  NSMutableSet<NSString *> *documentComponentsThatNeedBreaking = [NSMutableSet set];
  NSMutableSet<NSString *> *externalComponentsToBeRemoved = [NSMutableSet set];
  NSMutableDictionary<NSString *, DEComponent *> *updatedComponents = [NSMutableDictionary dictionary];

  // In this first loop we fix the case 1 and collect the patches that fall into cases 2,3 and 4
  // more info about the cases search for: OrigamiFileVersion::FixInconsitentVirtualSublayerComponent
  for (DEComponent *component in composition.documentComponents) {
    auto sublayerContainer = [component findSublayerContainer];
    if (sublayerContainer == nil) {
      continue;
    }

    auto containerLayer = [component.layerHierarchy find:sublayerContainer.identifier];

    if (containerLayer == nil) {
      // This is corrupt state, if you ever find this is something that is being hit often.
      // It means that we probably need to write a migration code here to fix this case
      // but also track down the reason compositions can get into this corrupt state.
      DECReportMustFix(
        @"This means there's a sublayer container in the subpatches but no match for it in the layer hierarchy. Therefore this file is corrupt. (file version %@)",
        @(fileVersion));
      continue;
    }

    // Find a missing sublayer component. (Case 1)
    // If there's a sublayer container that is missing its virtual sublayer.
    // In this case we don't have a way to recover if there was any data from the old virtual sublayer
    // but at least we can create one to make the composition consistent again.
    auto sublayer = containerLayer.sublayers.firstObject;
    if (sublayer == nil) {
      [updatedComponents addEntriesFromDictionary:_fixMissingVirtualComponent(component, containerLayer)];
      *didChange = YES;
      continue;
    }

    auto virtualSublayer = [component.patchGraph findPatchWithIdentifier:sublayer.identifier];

    if (virtualSublayer == nil) {
      // This is a corrupt state, if you ever find this is something that is being hit often.
      // It means that we probably need to write a migration code here to fix this case
      // but also track down the reason compositions can get into this corrupt state.
      DECReportMustFix(
        @"This means there's a virtual sublayer in the layer hierarchy but it's missing its counterpart in the patch graph. Therefore this file is corrupt. (file version %@)",
        @(fileVersion));
      continue;
    }

    if (!virtualSublayer.isVirtualLayer) {
      // This is an inconsistent state, it's less serious as being corrupt but if this is hit often
      // we probably need to write a migration code here to fix this case
      // and prevent this from happening.
      DECReportMustFix(@"The children of the sublayer container is not a virtual sublayer. (file version %@)",
                       @(fileVersion));
      continue;
    }

    // Case 3 & 4 (A sublayer component that exist in the external components).
    if ([composition externalComponentWithPrototype:virtualSublayer.prototype] != nil) {
      [documentComponentsThatNeedBreaking addObject:component.prototype];
      [externalComponentsToBeRemoved addObject:virtualSublayer.prototype];
      *didChange = YES;
    }

    // Case 2: When two or more components share the same virtual sublayer component.
    if ([virtualSublayersComponentsSet containsObject:virtualSublayer.prototype] &&
        [composition documentComponentWithPrototype:virtualSublayer.prototype]) {
      [documentComponentsThatNeedBreaking addObject:component.prototype];
      *didChange = YES;
    }

    [virtualSublayersComponentsSet addObject:virtualSublayer.prototype];
  }

  if (*didChange == NO) {
    return composition;
  }

  // We create this DEMainLookup as it is needed in some methods to update the new virtual sublayer
  // The lookup requires Values and Resources. However for this case we are not working with values/resources
  // we could easily pass empty dictionaries, but for consistency (in case they are needed in the future) we're passing the real ones
  DEMigrationsMainLookup *mainLookup = [[DEMigrationsMainLookup alloc] initWithComposition:composition
                                                                              staticValues:baseStaticValues
                                                                                 resources:resources];

  // In the second loop we fix case 2 and partially 3 and 4.
  // Partially means that is only fixing the side of document components, still needs to clear the externalComponents.
  for (DEComponent *component in composition.documentComponents) {
    if ([documentComponentsThatNeedBreaking containsObject:component.prototype]) {
      [updatedComponents addEntriesFromDictionary:_createNewVirtualSublayer(component, mainLookup)];
    }
  }

  auto updatedExternalComponents = [composition.legacyExternalComponents
    mapObjects:^id _Nullable(NSString *_Nonnull key, DEExternalComponent *_Nonnull obj, BOOL *_Nonnull stop) {
      if ([externalComponentsToBeRemoved containsObject:key]) {
        return nil;
      }
      return obj;
    }];

  return [[DEComposition alloc]
                initWithRoot:composition.root
    legacyDocumentComponents:[composition.legacyDocumentComponents dictionaryByAddingDictionary:updatedComponents]
    legacyExternalComponents:updatedExternalComponents
         componentSourceUUID:composition.componentSourceUUID];
#else
  // For Viewer just return the same composition
  return composition;
#endif
}

#pragma mark - AddTypeVarianceToJSONValuePatches

static BOOL _shouldAddTypeVariance(NSString *const prototype)
{
  return [prototype isEqualToString:DEPatchPrototypeObjectForKey] ||
    [prototype isEqualToString:DEPatchPrototypeValueAtPath] || [prototype isEqualToString:DEPatchPrototypeValueAtIndex];
}

static __kindof DEPatchContainer *_addTypeVarianceToJSONValuePatchesInContainer(__kindof DEPatchContainer *container,
                                                                                BOOL *didChange)
{
  // Add isVariant=YES to the output port on all ObjectForKey patches in container.
  for (DEPatchInstance *instance in container.patchGraph.patches) {
    if (_shouldAddTypeVariance(instance.prototype)) {
      if (instance.outputs.count != 1) {
        DECReportMustFix(@"Migration code wants to update a JSON patch but expects only one port, so skipping.");
        continue;
      }
      DEPatchInstance *const updated =
        [instance modelWithOutputs:[instance.outputs map:^id _Nullable(DEPortModel *_Nonnull output) {
                    DEPortEditorData *ed = output.editorData;
                    ed = [ed withIsVariant:YES];
                    ed = [ed withHiddenValue:NO]; // ArrayIndexPatch has this hidden, so sync too
                    return [output modelByApplyingEditorData:ed];
                  }]];

      if (instance != updated) {
        *didChange = YES;
        container = [container modelByReplacingPatch:instance withPatch:updated];
      }
    }
  }
  return container;
}

static DEExternalComponent *
_addTypeVarianceToJSONValuePatchesInExternalComponent(DEExternalComponent *externalComponent, BOOL *didChange)
{
  DEComponentAndValues *const updatedContainer = [externalComponent.container
    withUpdatedMain:_addTypeVarianceToJSONValuePatchesInContainer(externalComponent.container.component, didChange)];

  auto *const updatedDirectDependencies = [externalComponent.directDependencies
    mapObjects:^id _Nullable(
      NSString *_Nonnull prototype, DEExternalComponent *_Nonnull dependentExternalComponent, BOOL *_Nonnull stop) {
      return _addTypeVarianceToJSONValuePatchesInExternalComponent(dependentExternalComponent, didChange);
    }];

  return [[DEExternalComponent alloc] initWithContainer:updatedContainer directDependencies:updatedDirectDependencies];
}

/// Adds the type variance flag to the editor data on the output port so that
/// we can know that existing patches are all of the variance type Unstructured.
static DEComposition *DEAddTypeVarianceToJSONValuePatches(DEComposition *const composition, BOOL *didUpdate)
{
  DEComposition *updatedComposition = composition;

  {
    // Root
    BOOL didUpdateRoot = NO;
    auto *const updatedRoot = _addTypeVarianceToJSONValuePatchesInContainer(updatedComposition.root, &didUpdateRoot);
    if (didUpdateRoot && updatedRoot) {
      *didUpdate = YES;
      updatedComposition = [updatedComposition compositionWithRoot:updatedRoot];
    }
  }

  {
    // Document Components
    __block BOOL didUpdateComponents = NO;
    auto *const updatedComponents = [composition.legacyDocumentComponents
      mapObjects:^id _Nullable(NSString *_Nonnull prototype, DEComponent *_Nonnull component, BOOL *_Nonnull stop) {
        return _addTypeVarianceToJSONValuePatchesInContainer(component, &didUpdateComponents);
      }];
    if (didUpdateComponents && updatedComponents) {
      *didUpdate = YES;
      updatedComposition = [updatedComposition compositionWithLegacyDocumentComponents:updatedComponents];
    }
  }

  {
    // Cached External Components
    __block BOOL didUpdateExternalComponents = NO;
    auto *const updatedExternalComponents = [composition.legacyExternalComponents
      mapObjects:^id _Nullable(
        NSString *_Nonnull prototype, DEExternalComponent *_Nonnull externalComponent, BOOL *_Nonnull stop) {
        return _addTypeVarianceToJSONValuePatchesInExternalComponent(externalComponent, &didUpdateExternalComponents);
      }];
    if (didUpdateExternalComponents && updatedExternalComponents) {
      *didUpdate = YES;
      updatedComposition = [updatedComposition compositionWithLegacyExternalComponents:updatedExternalComponents];
    }
  }

  return updatedComposition;
}

#pragma mark - Migration

DEForcedMigrationResult
performForcedMigrationIfNeeded(DEComposition *const composition,
                               DIdentifierDictionary<DEValue *> *const rootValues,
                               NSDictionary<NSString *, DEComponentAndValues *> *documentComponentsAndValues,
                               DEFileMetadata *const fileMetadata,
                               NSDictionary<NSString *, id> *const oldRootEditorData,
                               NSArray<DEVariableValueItem *> *variableValueItems,
                               DIdentifierDictionary<DEResourceInfo *> *rootResources,
                               id<DEBuiltinMainLookup> builtinMainLookup,
                               DEForcedMigrationsSettings settings)
{
  using namespace diamond::engine;

  // Set this to YES if you changed anything, so we know to propagate.
  BOOL didAnythingChange = NO;
  // Set this to YES if you changed root or components, so we know to rebuild the derived container and values.
  BOOL shouldUpdateContainersAndValuesFromComposition = NO;

  DEComposition *updatedComposition = composition;
  DIdentifierDictionary<DEValue *> *updatedRootValues = rootValues;
  DIdentifierDictionary<DEResourceInfo *> *updatedRootResources = rootResources;
  DIdentifierMutableDictionary<DEValue *> *newValues = [DIdentifierMutableDictionary new];
  NSMutableSet<NSNumber *> *portValuesToRemove = [NSMutableSet set];
  DIdentifierMutableDictionary<DEValue *> *allValues = [DIdentifierMutableDictionary mutableCopyOf:rootValues];
  DIdentifierMutableDictionary<DEResourceInfo *> *allResourcesM =
    [DIdentifierMutableDictionary mutableCopyOf:rootResources];
  for (DEComponentAndValues *dc in documentComponentsAndValues.objectEnumerator) {
    [allValues addEntriesFrom:dc.staticValues];
    [allResourcesM addEntriesFrom:dc.resources];
  }
  DIdentifierDictionary<DEResourceInfo *> *allResources = allResourcesM.immutableCopy;

  if (fileMetadata.fileVersion < to_underlying(OrigamiFileVersion::FixInconsitentVirtualSublayerComponent)) {
    BOOL hasUpdates = NO;
    updatedComposition = DEFixInconsistentVirtualSublayers(
      updatedComposition, allValues.immutableCopy, allResources, fileMetadata.fileVersion, &hasUpdates);
    didAnythingChange = didAnythingChange || hasUpdates;

    shouldUpdateContainersAndValuesFromComposition = shouldUpdateContainersAndValuesFromComposition || hasUpdates;
  }

  if (fileMetadata.fileVersion < to_underlying(OrigamiFileVersion::AddTypeVarianceToJSONValuePatches)) {
    BOOL hasUpdates = NO;
    updatedComposition = DEAddTypeVarianceToJSONValuePatches(updatedComposition, &hasUpdates);
    didAnythingChange = didAnythingChange || hasUpdates;

    shouldUpdateContainersAndValuesFromComposition = shouldUpdateContainersAndValuesFromComposition || hasUpdates;
  }

  // This migrates documents to have component references. This is idempotent, so it can
  // be run on already migrated documents or documents with some component references, so
  // it is safe to run multiple times.
  // NOTE: If someone for some reason has writing component references off, then run this
  // on everything so that it can bring it back into sync.
  // NOTE: This is not run on documents that represent components themselves. Those will
  // be loaded into the library and they will be migrated upon insertion into another document,
  // if they do not already have component references.
  if (fileMetadata.fileVersion < to_underlying(OrigamiFileVersion::AddComponentReferencesToComponents) &&
      updatedComposition.root.prototype.length == 0 && !DEPreferences.xplatMigrateComponentReference) {
    DEComposition *const migratedComposition =
      [DComponentReferenceMigrator newWithComposition:updatedComposition].migratedComposition;
    if (migratedComposition != updatedComposition) {
      updatedComposition = migratedComposition;
      didAnythingChange = YES;
      shouldUpdateContainersAndValuesFromComposition = YES;
    }
  }

  // This migration clears out all unused external components. This will find the following:
  //
  // 1) External components that no longer have an instances.
  // 2) External components that were removed as part of any migrations.
  //
  // The logic here will make sure they are no longer in the composition and sending back
  // externalComponentsToRemove will make sure that the engine is told of their removal.
  //
  // NOTE: This should be the last thing that happens after all migrations!
  NSSet<NSString *> *externalComponentsToRemove = nil;
  {
    // Make sure we start with all components that were in the composition before (so we catch any that were
    // migrated away) and also with anything in the updated composition (so we catch anything migrated but
    // without instances).
    auto *const originalExternalComponentKeys =
      [[composition.externalComponents map:^id _Nullable(DEExternalComponent *externalComponent) {
        return externalComponent.prototype;
      }] setByAddingObjectsFromSet:[updatedComposition.externalComponents
                                     map:^id _Nullable(DEExternalComponent *externalComponent) {
                                       return externalComponent.prototype;
                                     }]];
    // Compare against all components that currently have instances in the updated composition.
    auto *const onlyUsedExternalComponentsKeys =
      [NSSet setWithArray:[updatedComposition externalComponentsWithInstances].allKeys];
    // Minus the sets to see what did exist but no longer has instances.
    NSMutableSet<NSString *> *externalComponentsToRemoveMutable = [originalExternalComponentKeys mutableCopy];
    [externalComponentsToRemoveMutable minusSet:onlyUsedExternalComponentsKeys];
    externalComponentsToRemove = [externalComponentsToRemoveMutable copy];

    if (externalComponentsToRemove.count) {
      // Remove components to remove from cached external components.
      NSDictionary<NSString *, DEExternalComponent *> *filteredExternalComponents =
        [updatedComposition.legacyExternalComponents
          mapObjects:^DEExternalComponent *(NSString *key, DEExternalComponent *ec, BOOL *stop) {
            return [externalComponentsToRemove containsObject:key] ? nil : ec;
          }];
      updatedComposition = [updatedComposition compositionWithLegacyExternalComponents:filteredExternalComponents];
      didAnythingChange = YES;
    }
  }

  if (shouldUpdateContainersAndValuesFromComposition) {
    // Now we need to rebundle values, resources for both the root and the document components.
    DIdentifierDictionary<DEValue *> *allStaticValues = allValues.immutableCopy;

    // Root
    updatedRootValues = nil;
    updatedRootResources = nil;
    _getStaticValuesAndResourcesForContainer(
      updatedComposition.root, allStaticValues, allResources, &updatedRootValues, &updatedRootResources);

    // Document components
    documentComponentsAndValues = [updatedComposition.legacyDocumentComponents
      mapObjects:^DEComponentAndValues *(__unused NSString *prototype, DEComponent *dc, __unused BOOL *stop) {
        DIdentifierDictionary<DEValue *> *outStaticValuesForContainer = nil;
        DIdentifierDictionary<DEResourceInfo *> *outResourcesForContainer = nil;
        _getStaticValuesAndResourcesForContainer(
          dc, allStaticValues, allResources, &outStaticValuesForContainer, &outResourcesForContainer);
        return [[DEComponentAndValues alloc] initWithMain:dc
                                             staticValues:outStaticValuesForContainer
                                                resources:outResourcesForContainer];
      }];
  }

  return {
    .didAnythingChange = didAnythingChange,

    .composition = updatedComposition,
    .rootValues = updatedRootValues,
    .rootResources = updatedRootResources,
    .documentComponentsAndValues = documentComponentsAndValues,

    .portValuesToAdd = newValues.immutableCopy,
    .portValuesToRemove = [portValuesToRemove copy],

    .externalComponentsToRemove = [externalComponentsToRemove copy],
  };
}

static DEComponentAndValues *_Nullable validateComponent(DEComponentAndValues *const component)
{
  NSArray<NSError *> *errors = nil;
  DEComponentUpgradeResult *validated = [DEPatchContainerValidator validateContainer:component.component
                                                                        staticValues:component.staticValues
                                                                           outErrors:&errors];
  if (validated.upgradedRootPatch == nil) {
    return nil;
  }
  if (validated.upgradedRootPatch != component.component || validated.portValuesToAdd.count > 0 ||
      validated.portValuesToRemove.count > 0) {
    DCLogDebug(@"Component %@ was invalid, but we were able to make it valid.", component.prototype);
    DIdentifierMutableDictionary<DEValue *> *newExternalComponentValues =
      [DIdentifierMutableDictionary mutableCopyOf:component.staticValues];
    [newExternalComponentValues addEntriesFrom:validated.portValuesToAdd];
    return [[DEComponentAndValues alloc] initWithMain:validated.upgradedRootPatch
                                         staticValues:newExternalComponentValues.immutableCopy
                                            resources:component.resources];
  } else {
    // Nothing happened
    return component;
  }
}

static DEExternalComponent *_Nullable validateExternalComponent(DEExternalComponent *const component)
{
  __block BOOL didAnythingChange = NO;
  NSDictionary<NSString *, DEExternalComponent *> *validatedDeps = [component.directDependencies
    mapObjects:^DEExternalComponent *(__unused NSString *key, DEExternalComponent *dep, __unused BOOL *stop) {
      DEExternalComponent *validated = validateExternalComponent(dep);
      if (validated && validated != dep) {
        didAnythingChange = YES;
      }
      return validated;
    }];
  if (validatedDeps.count != component.directDependencies.count) {
    return nil;
  }

  DEComponentAndValues *validatedContainer = validateComponent(component.container);
  if (!validatedContainer) {
    return nil;
  }

  if (validatedContainer != component.container) {
    didAnythingChange = YES;
  }

  if (didAnythingChange) {
    return [[DEExternalComponent alloc] initWithContainer:validatedContainer directDependencies:validatedDeps];
  } else {
    return component;
  }
}

DEForcedMigrationResult
validateComposition(DEComposition *const composition,
                    DIdentifierDictionary<DEValue *> *const rootValues,
                    DIdentifierDictionary<DEResourceInfo *> *rootResources,
                    NSDictionary<NSString *, DEComponentAndValues *> *documentComponentsAndValues,
                    NSError **_Nullable error)
{
  __block BOOL didAnythingChange = NO;
  DEForcedMigrationResult unmodifiedResult = {
    .didAnythingChange = didAnythingChange,
    .composition = composition,
    .rootValues = rootValues,
    .rootResources = rootResources,
    .documentComponentsAndValues = documentComponentsAndValues,
    .portValuesToAdd = [DIdentifierDictionary new],
    .portValuesToRemove = [NSSet set],
  };

  DEComponentUpgradeResult *validatedRoot = [DEPatchContainerValidator validateContainer:composition.root
                                                                            staticValues:rootValues
                                                                               outErrors:nil];
  DIdentifierDictionary<DEValue *> *newRootValues = rootValues;
  DIdentifierMutableDictionary<DEValue *> *portValuesToAdd = [DIdentifierMutableDictionary new];
  NSMutableSet<NSNumber *> *portValuesToRemove = [NSMutableSet set];

  if (validatedRoot.upgradedRootPatch == nil) {
    if (error) {
      *error = [NSError invalidCompositionError];
    }
    return unmodifiedResult;
  } else if (validatedRoot.upgradedRootPatch != composition.root) {
    // TODO: Should we somehow warn the user about what happened?
    DCLogVerbose(@"Composition was invalid, but we were able to make it valid.");
    didAnythingChange = YES;
  }

  if (validatedRoot.portValuesToAdd.count) {
    didAnythingChange = YES;
    newRootValues = [newRootValues dictionaryByAddingDictionary:validatedRoot.portValuesToAdd];
    [portValuesToAdd addEntriesFrom:validatedRoot.portValuesToAdd];
    [portValuesToRemove unionSet:validatedRoot.portValuesToRemove];
  }

  __block NSError *documentComponentsError = nil;
  NSDictionary<NSString *, DEComponentAndValues *> *upgradedComponents =
    [documentComponentsAndValues mapObjects:^id(NSString *key, DEComponentAndValues *dc, BOOL *stop) {
      DEComponentUpgradeResult *validated = [DEPatchContainerValidator validateContainer:dc.component
                                                                            staticValues:dc.staticValues
                                                                               outErrors:nil];
      if (validated.upgradedRootPatch == nil) {
        documentComponentsError = [NSError invalidCompositionError];
        *stop = YES;
        return dc;
      }
      if (validated.upgradedRootPatch != dc.component || validated.portValuesToAdd.count > 0 ||
          validated.portValuesToRemove.count > 0) {
        didAnythingChange = YES;
        // TODO: Should we somehow warn the user about what happened?
        DCLogVerbose(@"Composition was invalid, but we were able to make it valid.");
        [portValuesToAdd addEntriesFrom:validated.portValuesToAdd];
        [portValuesToRemove unionSet:validatedRoot.portValuesToRemove];
        const auto updatedValues = [dc.staticValues dictionaryByAddingDictionary:validated.portValuesToAdd];
        return [[DEComponentAndValues alloc] initWithMain:validated.upgradedRootPatch
                                             staticValues:updatedValues
                                                resources:dc.resources];
      } else {
        // Nothing happened
        return dc;
      }
    }];

  if (documentComponentsError) {
    if (error) {
      *error = documentComponentsError;
    }
    return unmodifiedResult;
  }

  NSDictionary<NSString *, DEExternalComponent *> *upgradedExternalComponents = [composition.legacyExternalComponents
    mapObjects:^DEExternalComponent *(NSString *key, DEExternalComponent *ec, BOOL *stop) {
      DEExternalComponent *_Nullable validated = validateExternalComponent(ec);
      if (!validated) {
        return nil;
      }
      if (validated != ec) {
        didAnythingChange = YES;
      }
      return validated;
    }];

  NSError *externalComponentError = nil;
  if (upgradedExternalComponents.count != composition.externalComponents.count) {
    externalComponentError = [NSError invalidCompositionError];
  }

  if (externalComponentError) {
    if (error) {
      *error = externalComponentError;
    }
    return unmodifiedResult;
  }

  if (!didAnythingChange) {
    return unmodifiedResult;
  }

  DEComposition *upgradedComposition = [composition compositionWithRoot:validatedRoot.upgradedRootPatch];
  upgradedComposition = [upgradedComposition
    compositionWithLegacyDocumentComponents:[upgradedComponents mapObjects:^DEComponent *(__unused NSString *key,
                                                                                          DEComponentAndValues *dc,
                                                                                          __unused BOOL *stop) {
      return dc.component;
    }]];
  upgradedComposition = [upgradedComposition compositionWithLegacyExternalComponents:upgradedExternalComponents];
  upgradedComposition = [upgradedComposition compositionByFixingComponentOrderingInRoot];

  return {
    .didAnythingChange = YES,

    .composition = upgradedComposition,
    .rootValues = newRootValues,
    .rootResources = rootResources,
    .documentComponentsAndValues = upgradedComponents,
    .portValuesToAdd = portValuesToAdd.immutableCopy,
    .portValuesToRemove = [portValuesToRemove copy],
  };
}

DEForcedMigrationResult
performMigrationIfNeededAndValidate(DEComposition *const composition,
                                    DIdentifierDictionary<DEValue *> *const rootValues,
                                    NSDictionary<NSString *, DEComponentAndValues *> *documentComponentsAndValues,
                                    DEFileMetadata *const fileMetadata,
                                    NSDictionary<NSString *, id> *const oldRootEditorData,
                                    NSArray<DEVariableValueItem *> *variableValueItems,
                                    DIdentifierDictionary<DEResourceInfo *> *rootResources,
                                    id<DEBuiltinMainLookup> builtinMainLookup,
                                    DEForcedMigrationsSettings settings,
                                    DEForcedMigrationBlock _Nullable additionalForcedUpgradeBlock,
                                    NSError **_Nullable error)
{
  DEForcedMigrationResult afterMigration = performForcedMigrationIfNeeded(composition,
                                                                          rootValues,
                                                                          documentComponentsAndValues,
                                                                          fileMetadata,
                                                                          oldRootEditorData,
                                                                          variableValueItems,
                                                                          rootResources,
                                                                          builtinMainLookup,
                                                                          settings);

  if (additionalForcedUpgradeBlock) {
    afterMigration = additionalForcedUpgradeBlock(afterMigration);
  }

  DEForcedMigrationResult afterValidation = validateComposition(afterMigration.composition,
                                                                afterMigration.rootValues,
                                                                afterMigration.rootResources,
                                                                afterMigration.documentComponentsAndValues,
                                                                error);
  return {
    .didAnythingChange = afterMigration.didAnythingChange || afterValidation.didAnythingChange,

    .composition = afterValidation.composition,
    .rootValues = afterValidation.rootValues,
    .rootResources = afterValidation.rootResources,
    .documentComponentsAndValues = afterValidation.documentComponentsAndValues,

    .portValuesToAdd = [afterMigration.portValuesToAdd dictionaryByAddingDictionary:afterValidation.portValuesToAdd],
    .portValuesToRemove =
      [afterMigration.portValuesToRemove setByAddingObjectsFromSet:afterValidation.portValuesToRemove],

    .externalComponentsToRemove = afterMigration.externalComponentsToRemove,
  };
}

NS_ASSUME_NONNULL_END
