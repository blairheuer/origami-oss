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

#import "DEInsertionModel+UpgradePatches.h"

#import <EditorLib/DEPatchLibrary.h>
#import <EditorLib/DEPatchLibraryMain.h>
#import <EditorLib/DEPatchUpgradeResult.h>
#import <EditorModel/DEModel.h>
#import <EditorRemodel/DEEditorFocus.h>
#import <Log/DLog.h>
#import <Model/DComponentReference+Utils.h>
#import <Model/DComponentReferenceMigrator.h>
#import <Model/DECanvasStateModel.h>
#import <Model/DEComponentAndValues+Utils.h>
#import <Model/DEComposition.h>
#import <Model/DEConnectionModel+Utils.h>
#import <Model/DELayer+Mutations.h>
#import <Model/DEModelControllerForcedMigrations.h>
#import <Model/DEPatchEditorData.h>
#import <Model/DEPatchInstance+TypeVariance.h>
#import <Model/DEPatchModel+Classifications.h>
#import <Model/DEPatchModel+Mutations.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEPatchModel+Utils.h>
#import <Model/DEPatchUpgradeUtils.h>
#import <Model/DEPortEditorData.h>
#import <Model/DEPortModel+Mutations.h>
#import <Model/DEResourceInfo.h>
#import <DiamondPreferences/DEPreferences.h>
#import <Utils/NSArray+DAdditions.h>
#import <Utils/NSSet+DAdditions.h>

#import "DEInsertionModel+Mutations.h"
#import "DEPatchUpgradeBindingsToDimensionOperation.h"
#import "DEPatchUpgradeCastValuesOperation.h"
#import "DEPatchUpgradeFixDuplicateShadowColorPortOperation.h"
#import "DEPatchUpgradeLayoutPropertiesOperation.h"
#import "DEPatchUpgradeReplaceWithLibraryVersionOperation.h"
#import "DEPatchUpgradeScrollSettingsJumpStyleOperation.h"
#import "DEPatchUpgradeSizeToDimensionOperation.h"
#import "DEPatchUpgradeStylesOperation.h"
#import "DEPatchUpgradeTextPropertiesOperation.h"
#import "DEPatchUpgradeToDimensionOperation.h"

@implementation DEInsertionModel (UpgradePatches)

+ (DEForcedMigrationResult)upgradeBuiltinsInComposition:(DEForcedMigrationResult)forcedMigrationResult
                                           patchLibrary:(DEPatchLibrary *)patchLibrary
                                       staticPortValues:(DIdentifierDictionary<DEValue *> *)staticPortValues
{
  if (DEInsertionModel *rootUpgrade = [self upgradeContainer:forcedMigrationResult.composition.root
                                            staticPortValues:forcedMigrationResult.rootValues
                                                patchLibrary:patchLibrary
                                              upgradedStyles:nil
                                        outUpgradeReferences:nil]) {
    forcedMigrationResult.didAnythingChange = YES;
    forcedMigrationResult.composition = [forcedMigrationResult.composition compositionWithRoot:rootUpgrade.patch];

    forcedMigrationResult.portValuesToAdd =
      [forcedMigrationResult.portValuesToAdd dictionaryByAddingDictionary:rootUpgrade.values];
    forcedMigrationResult.portValuesToRemove =
      [forcedMigrationResult.portValuesToRemove setByAddingObjectsFromArray:rootUpgrade.portValuesToRemove];
    forcedMigrationResult.rootValues =
      [forcedMigrationResult.rootValues dictionaryByAddingDictionary:rootUpgrade.values
                                     andRemovingValuesForIdentifiers:rootUpgrade.portValuesToRemove];

    DIdentifierMutableDictionary<DEResourceInfo *> *rootResources = [DIdentifierMutableDictionary new];
    for (DEResourceInfo *resource in rootUpgrade.resources) {
      rootResources[resource.opaque] = resource;
    }
    forcedMigrationResult.rootResources =
      [forcedMigrationResult.rootResources dictionaryByAddingDictionary:rootResources.immutableCopy];
  }

  NSMutableDictionary<NSString *, DEComponentAndValues *> *updatedMainComponents =
    [forcedMigrationResult.documentComponentsAndValues mutableCopy];
  for (NSString *key in forcedMigrationResult.documentComponentsAndValues) {
    DEComponentAndValues *documentComponentAndValues = forcedMigrationResult.documentComponentsAndValues[key];
    if (DEInsertionModel *componentUpgrade = [self upgradeContainer:documentComponentAndValues.component
                                                   staticPortValues:documentComponentAndValues.staticValues
                                                       patchLibrary:patchLibrary
                                                     upgradedStyles:nil
                                               outUpgradeReferences:nil]) {
      forcedMigrationResult.didAnythingChange = YES;

      DEComponent *newMainComponent = componentUpgrade.patch;
      DIdentifierDictionary<DEValue *> *staticValues =
        [documentComponentAndValues.staticValues dictionaryByAddingDictionary:componentUpgrade.values
                                              andRemovingValuesForIdentifiers:componentUpgrade.portValuesToRemove];
      DIdentifierMutableDictionary<DEResourceInfo *> *resources =
        [DIdentifierMutableDictionary mutableCopyOf:documentComponentAndValues.resources];
      for (DEResourceInfo *resource in componentUpgrade.resources) {
        resources[resource.opaque] = resource;
      }
      DEComponentAndValues *newMainComponentAndValues =
        [[DEComponentAndValues alloc] initWithMain:newMainComponent
                                      staticValues:staticValues
                                         resources:resources.immutableCopy];
      updatedMainComponents[newMainComponent.prototype] = newMainComponentAndValues;

      forcedMigrationResult.portValuesToAdd =
        [forcedMigrationResult.portValuesToAdd dictionaryByAddingDictionary:componentUpgrade.values];
      forcedMigrationResult.portValuesToRemove =
        [forcedMigrationResult.portValuesToRemove setByAddingObjectsFromArray:componentUpgrade.portValuesToRemove];
    }
  }

  forcedMigrationResult.documentComponentsAndValues = [updatedMainComponents copy];
  NSMutableDictionary<NSString *, DEComponent *> *componentsWithoutValues = [NSMutableDictionary new];
  for (NSString *key in updatedMainComponents) {
    componentsWithoutValues[key] = updatedMainComponents[key].component;
  }
  forcedMigrationResult.composition =
    [forcedMigrationResult.composition compositionWithLegacyDocumentComponents:componentsWithoutValues];

  return forcedMigrationResult;
}

+ (nullable instancetype)upgradeComposition:(DEComposition *)composition
                               patchLibrary:(DEPatchLibrary *)patchLibrary
                           staticPortValues:(DIdentifierDictionary<DEValue *> *)staticPortValues
                             upgradedStyles:(NSDictionary<NSString *, DEStyledSystemInfo *> *)styles
                      onlyUpgradeReferences:(nullable NSSet<DEUpgradeReferences *> *)onlyUpgradeReferences
                       outUpgradeReferences:(NSSet<DEUpgradeReferences *> **)outUpgradeReferences
{
  NSMutableSet<DEUpgradeReferences *> *const upgradeReferences = [NSMutableSet set];

  BOOL hadUpgrade = NO;

  // Build a set of components to upgrade based on prototype if provided a set of upgrade references.
  NSSet<NSString *> *onlyUpgradePrototypes = nil;
  if (onlyUpgradeReferences) {
    onlyUpgradePrototypes = [onlyUpgradeReferences map:^id(DEUpgradeReferences *upgradeReference) {
      return upgradeReference.fromPrototype;
    }];
  }

  DEInsertionModel *insertionModel = [DEInsertionModel modelWithPatch:composition.root];

  for (DEExternalComponent *const compositionExternalMain in composition.externalComponents) {
    // If we are filtering by prototypes, then check that this is a component we want to upgrade.
    if (onlyUpgradePrototypes != nil && ![onlyUpgradePrototypes containsObject:compositionExternalMain.prototype]) {
      continue; // Don't upgrade prototype if not specified
    }

    // Find the main from the library to check if we need to upgrade to it.
    // First look by component reference and then by prototype.
    DEExternalComponent *const libraryMain =
      ([patchLibrary defaultMainForComponentReference:compositionExternalMain.component.componentReference]
         ?: [patchLibrary defaultMainForPrototype:compositionExternalMain.prototype])
        .externalComponent;
    if (!libraryMain) {
      continue; // Can't offer an upgrade if we can't find the main from the library
    }

    BOOL shouldUpgrade = NO;

    // Check for needing upgrade based on component reference, if enabled and if possible.
    BOOL needsToCheckUpgradeWithEquality = YES; // Need to check equality unless determined with component reference

    const auto shouldUpgradeBasedOnComponentReference =
      [compositionExternalMain shouldUpgradeToExternalComponentUsingComponentReferences:libraryMain];
    if (shouldUpgradeBasedOnComponentReference.has_value()) {
      shouldUpgrade = *shouldUpgradeBasedOnComponentReference;
      needsToCheckUpgradeWithEquality = NO;
    }

    // If we didn't figure this out based on the component reference, then do it based on equality.
    if (needsToCheckUpgradeWithEquality) {
      // If we get here, we need to make sure that component references are stripped from
      // both components to compare them directly.
      auto *const libraryMainWithoutComponentReferences =
        [DComponentReferenceMigrator externalComponentWithoutComponentReferencesRecursively:libraryMain];
      auto *const compositionMainWithoutComponentReferences =
        [DComponentReferenceMigrator externalComponentWithoutComponentReferencesRecursively:compositionExternalMain];
      if (DEPreferences.strictComponentUpgradeEquality) {
        shouldUpgrade = ![libraryMainWithoutComponentReferences isEqual:compositionMainWithoutComponentReferences];
      } else {
        shouldUpgrade =
          ![libraryMainWithoutComponentReferences isKindOfEqual:compositionMainWithoutComponentReferences];
      }
    }
    if (shouldUpgrade) {
      hadUpgrade = YES;
      // This main component needs upgrading
      insertionModel = [insertionModel addExternalComponentMain:libraryMain];

      [upgradeReferences
        addObject:[[DEUpgradeReferences alloc] initWithFromPrototype:compositionExternalMain.prototype
                                              fromComponentReference:compositionExternalMain.componentReference
                                                         toPrototype:libraryMain.prototype
                                                toComponentReference:libraryMain.componentReference]];
    }
  }

  // Set the out array of upgraded patches
  if (outUpgradeReferences) {
    *outUpgradeReferences = [upgradeReferences copy];
  }

  if (hadUpgrade) {
    // The whole point of this upgrade is to upgrade components, so it isn't a "conflict" when the new components are inserted
    insertionModel =
      [insertionModel insertionModelWithComponentConflictBehavior:
                        DEComponentConflictBehaviorDiscardExistingAndUpgradeInstancesToIncomingComponent];
    return insertionModel;
  } else {
    return nil;
  }
}

/*
 Note that all operations today upgrade the subpatches of a container. No upgrade operations
 yet upgrade the actual container (such as upgrading inputs/outputs of a document component).
 If we want that in the future they should probably be a different type of upgrade.
 */
+ (nullable DEInsertionModel *)upgradeContainer:(DEPatchContainer *)container
                               staticPortValues:(DIdentifierDictionary<DEValue *> *)staticPortValues
                                   patchLibrary:(DEPatchLibrary *)library
                                 upgradedStyles:(NSDictionary<NSString *, DEStyledSystemInfo *> *)styles
                           outUpgradeReferences:(NSMutableSet<DEUpgradeReferences *> *)outUpgradeReferences
{
  // We pass the same map into all the operations so that identifiers will match up
  DEIdentifierMap changeMap = DEIdentifierMapForReshufflingNotForLocalComponents();

  DEInsertionModel *originalContainerInsertionModel = [DEInsertionModel modelWithPatch:container];
  DEInsertionModel *withUpgradesInsertionModel = originalContainerInsertionModel;

  for (DEPatchInstance *subpatch in container.patchGraph.patches) {
    DEPatchInstance *originalSubpatch = subpatch;
    DEPatchInstance *upgradedSubpatch = subpatch;

    NSArray *operationClasses = operationClassesForUpgrade();
    for (Class operationClass in operationClasses) {
      // If this operation doesn't need to run for this patch we can just continue
      if (![operationClass operationValidForPatch:subpatch parentContainer:container]) {
        continue;
      }

      // Perform the upgrade operation
      DEPatchUpgradeResult *result = [operationClass performUpgradeOnPatch:subpatch
                                                             identifierMap:changeMap
                                                             originalPatch:originalSubpatch
                                                                 container:container
                                            currentContainerInsertionModel:withUpgradesInsertionModel
                                                      baseStaticPortValues:staticPortValues
                                                              patchLibrary:library
                                                            upgradedStyles:styles];

      BOOL hasChanges = NO;

      // Did we upgrade a patch?
      if (result.upgradedPatch) {
        // Updated our upgraded patch so future operations can chain updates on
        upgradedSubpatch = static_cast<DEPatchInstance *>(result.upgradedPatch);
        hasChanges = YES;
      }

      // Did we mutate our insertion model?
      if (result.currentContainerInsertionModelWithUpgrades &&
          withUpgradesInsertionModel != result.currentContainerInsertionModelWithUpgrades) {
        withUpgradesInsertionModel = result.currentContainerInsertionModelWithUpgrades;
        // When our insertion model changes our currentContainer may also change, so update it here
        container = withUpgradesInsertionModel.patch;
        hasChanges = YES;
      }

      // We add the patch to the list either if the patch has been directly upgraded
      // or the patch caused a change in the insertion model, like updated values.
      if (hasChanges) {
        // We add the original patch. This is an NSSet so it's ok if we try to add multiple times
        [outUpgradeReferences
          addObject:[[DEUpgradeReferences alloc] initWithFromPrototype:originalSubpatch.prototype

                                                fromComponentReference:originalSubpatch.componentReference
                                                           toPrototype:upgradedSubpatch.prototype
                                                  toComponentReference:upgradedSubpatch.componentReference]];
      }
    }
  }

  if (![originalContainerInsertionModel isEqualToInsertionModel:withUpgradesInsertionModel]) {
    return withUpgradesInsertionModel;
  } else {
    // No upgrade happened
    return nil;
  }
}

NS_INLINE NSArray<Class> *operationClassesForUpgrade()
{
  NSArray<Class> *upgradeOperations = @[
    /**
     Note: This must be run before any other operations as they can magnify this bug when executed. The bug fix removes duplicate ports with the same tag, which could break other operations.
     */
    [DEPatchUpgradeFixDuplicateShadowColorPortOperation class],

    // Rest of patch upgrades go here.
    [DEPatchUpgradeReplaceWithLibraryVersionOperation class],
    [DEPatchUpgradeLayoutPropertiesOperation class],
    [DEPatchUpgradeTextPropertiesOperation class],
    [DEPatchUpgradeToDimensionOperation class],
    [DEPatchUpgradeSizeToDimensionOperation class],
    [DEPatchUpgradeBindingsToDimensionOperation class],
    [DEPatchUpgradeScrollSettingsJumpStyleOperation class],
    [DEPatchUpgradeCastValuesOperation class],
    [DEPatchUpgradeStylesOperation class],
  ];

  // If we are doing migration in cross-platform, then remove it from here.
  // Removing here versus adding at the end above just in case the order matters.
  if (DEPreferences.xplatMigrateBuiltins) {
    upgradeOperations = [upgradeOperations filter:^BOOL(Class _Nonnull obj) {
      return obj != [DEPatchUpgradeReplaceWithLibraryVersionOperation class];
    }];
  }

  return upgradeOperations;
}

@end
