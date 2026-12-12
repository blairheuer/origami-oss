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

#import "DECompositionDiff.h"

#import <DEReportObjC/DEReportObjC.h>
#import <Model/DComponentReference.h>
#import <Model/DComponentReference+Mutations.h>
#import <Model/DComponentReference+Utils.h>
#import <Model/DEComposition.h>
#import <Model/DEContainerDiff.h>
#import <Model/DELayerHierarchy.h>
#import <Model/DELayerHierarchyDiff.h>
#import <Model/DEPatchAndValuesModel.h>
#import <Model/DEPatchGraphDiff.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPatchModel+Mutations.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DIdentifierMutableDictionary.h>
#import <DiamondPreferences/DEPreferences.h>

@implementation DECompositionDiff {
  DIdentifierMutableDictionary<__kindof DEContainerDiff *> *_containerDiffsById;
}

+ (nullable instancetype)diffChangesFromComposition:(DEComposition *)oldComposition
                                      toComposition:(DEComposition *)newComposition
{
  __block DERootDiff *changedRoot = nil;
  NSMutableArray<DEComponentDiff *> *const changedComponents = [NSMutableArray new];

  NSMutableDictionary<NSString *, DEComponent *> *const insertedComponents = [NSMutableDictionary new];
  NSMutableDictionary<NSString *, DEComponent *> *const deletedComponents = [NSMutableDictionary new];

  auto checkAndRecordChanges =
    ^(__kindof DEPatchContainer *containerInOld, __kindof DEPatchContainer *containerInNew, BOOL isRoot) {
      // Equal so no changes
      if (containerInNew == containerInOld) {
        return;
      } else if (isRoot) {
        auto *const rootDiff = [DERootDiff diffChangesFromRoot:containerInOld toRoot:containerInNew];
        if (rootDiff.didAnythingChange) {
          changedRoot = rootDiff;
        }
      } else {
        auto *const componentDiff = [DEComponentDiff diffChangesFromComponent:containerInOld
                                                                  toComponent:containerInNew];
        if (componentDiff.didAnythingChange) {
          [changedComponents addObject:componentDiff];
        }
      }
    };

  // Diff root
  checkAndRecordChanges(oldComposition.root, newComposition.root, YES);

  // Diff document components
  for (DEComponent *componentInNew in newComposition.documentComponents) {
    if (DEComponent *componentInOld = [oldComposition documentComponentWithPrototype:componentInNew.prototype]) {
      checkAndRecordChanges(componentInOld, componentInNew, NO);
    } else {
      DEComponent *newComponent = componentInNew;

      if (componentInNew.componentReference.isEmpty) {
        // NOTE: THIS IS VERY IMPORTANT. THIS IS A NEW COMPONENT THAT MUST HAVE ITS COMPONENT REFERENCE SETUP.
        //
        // Newly created components should have their component reference generated, but if not then
        // we will add it here and then make sure to use this updated version in the compositon below.
        //
        // This is a little side-effect-y but this should not be happening.
        newComponent = [newComponent
          modelWithComponentReference:[DComponentReference componentReferenceForNewDocumentComponentMain]];

        DEReportMustFix(@"Newly created component main should have had a component main already created.");
      }

      // This must be a new component
      insertedComponents[newComponent.prototype] = newComponent;
    }
  }
  for (DEComponent *componentInOld in oldComposition.documentComponents) {
    const BOOL componentWasDeleted = [newComposition documentComponentWithPrototype:componentInOld.prototype] == nil;
    if (componentWasDeleted) {
      deletedComponents[componentInOld.prototype] = componentInOld;
    }
  }

  // NOTE: THIS IS VERY IMPORTANT. THIS IS WHAT PROPAGATES VERSION UUID CHANGES IN COMPONENTS BACK TO THE MODEL.
  // If we inserted or updated any document components, then we will have updated their DComponentReference,
  // so make sure to sync them back to the composition.
  if (changedComponents.count || insertedComponents.count) {
    NSMutableDictionary<NSString *, DEComponent *> *const newCompositionUpdatedComponents =
      [newComposition.legacyDocumentComponents mutableCopy];
    // Chanaged document components all have updated versionUUIDs.
    [changedComponents
      enumerateObjectsUsingBlock:^(DEComponentDiff *_Nonnull componentDiff, NSUInteger idx, BOOL *_Nonnull stop) {
        if (auto *const updatedComponent = componentDiff.updatedContainer) {
          newCompositionUpdatedComponents[updatedComponent.prototype] = updatedComponent;
        } else {
          DECReportMustFix(@"ComponentDiff did not seem to have an updated component!");
        }
      }];
    // Inserted document components will have a generated mainUUID and versionUUID.
    [insertedComponents enumerateKeysAndObjectsUsingBlock:^(NSString *_Nonnull insertedComponentPrototype,
                                                            DEComponent *_Nonnull insertedComponent,
                                                            BOOL *_Nonnull stop) {
      newCompositionUpdatedComponents[insertedComponentPrototype] = insertedComponent;
    }];
    newComposition = [newComposition compositionWithLegacyDocumentComponents:[newCompositionUpdatedComponents copy]];
  }

  // Diff externalComponents
  NSMutableDictionary<NSString *, DEExternalComponent *> *updatedExternalComponents = [NSMutableDictionary dictionary];
  NSMutableDictionary<NSString *, DEExternalComponent *> *insertedExternalComponents = [NSMutableDictionary dictionary];
  NSMutableDictionary<NSString *, DEExternalComponent *> *deletedExternalComponents = [NSMutableDictionary dictionary];
  for (DEExternalComponent *const componentInNew in newComposition.externalComponents) {
    if (DEExternalComponent *componentInOld =
          [oldComposition externalComponentWithPrototype:componentInNew.prototype]) {
      if (![componentInNew isEqual:componentInOld]) {
        updatedExternalComponents[componentInNew.prototype] = componentInNew;
      }
    } else {
      insertedExternalComponents[componentInNew.prototype] = componentInNew;
    }
  }
  for (DEExternalComponent *const componentInOld in oldComposition.externalComponents) {
    const BOOL componentWasDeleted = [newComposition externalComponentWithPrototype:componentInOld.prototype] == nil;
    if (componentWasDeleted) {
      deletedExternalComponents[componentInOld.prototype] = componentInOld;
    }
  }

  NSMutableArray<__kindof DEContainerDiff *> *const changedContainers = [changedComponents mutableCopy];
  if (changedRoot) {
    [changedContainers addObject:changedRoot];
  }

  return [[DECompositionDiff alloc] initWithUpdatedComposition:newComposition
                                             changedContainers:changedContainers
                                            insertedComponents:insertedComponents
                                             deletedComponents:deletedComponents
                                     updatedExternalComponents:updatedExternalComponents
                                    insertedExternalComponents:insertedExternalComponents
                                     deletedExternalComponents:deletedExternalComponents];
}

- (instancetype)initWithUpdatedComposition:(DEComposition *)updatedComposition
                         changedContainers:(NSArray<__kindof DEContainerDiff *> *)changedContainers
                        insertedComponents:(NSDictionary<NSString *, DEComponent *> *)insertedComponents
                         deletedComponents:(NSDictionary<NSString *, DEComponent *> *)deletedComponents
                 updatedExternalComponents:(NSDictionary<NSString *, DEExternalComponent *> *)updatedExternalComponents
                insertedExternalComponents:(NSDictionary<NSString *, DEExternalComponent *> *)insertedExternalComponents
                 deletedExternalComponents:(NSDictionary<NSString *, DEExternalComponent *> *)deletedExternalComponents
{
  self = [super init];
  if (self) {
    NSMutableSet<NSNumber *> *changedContainerIDs = [NSMutableSet set];
    NSMutableDictionary<NSString *, DEComponent *> *updatedComponents = [NSMutableDictionary dictionary];

    _containerDiffsById = [DIdentifierMutableDictionary new];

    for (DEContainerDiff *diff in changedContainers) {
      [_containerDiffsById setObject:diff forIdentifier:diff.identifier];

      [changedContainerIDs addObject:@(diff.identifier)];

      if (![updatedComposition isRoot:diff.identifier]) {
        NSString *prototype = diff.patchGraphDiff.updatedPatch.prototype;
        updatedComponents[prototype] = [updatedComposition documentComponentWithPrototype:prototype];
      }
    }

    _updatedComponents = [updatedComponents copy];
    _changedContainers = [changedContainerIDs copy];
    _insertedComponents = [insertedComponents copy];
    _deletedComponents = [deletedComponents copy];

    _updatedComposition = updatedComposition;

    _updatedExternalComponents = [updatedExternalComponents copy];
    _insertedExternalComponents = [insertedExternalComponents copy];
    _deletedExternalComponents = [deletedExternalComponents copy];
  }
  return self;
}

- (nullable DERootDiff *)diffForRoot
{
  DEIdentifier rootID = self.updatedComposition.root.identifier;
  return static_cast<DERootDiff *>([self diffForChangedContainer:rootID]);
}

- (nullable __kindof DEContainerDiff *)diffForChangedContainer:(DEIdentifier)rootOrComponentId
{
  if (DEContainerDiff *diff = _containerDiffsById[rootOrComponentId]) {
    return diff;
  }
  return nil;
}

- (nullable NSArray<DELayerHierarchyEdit *> *)layerHierarchyEditScriptFor:(DEIdentifier)rootOrComponentId
{
  if (DEContainerDiff *diff = _containerDiffsById[rootOrComponentId]) {
    return diff.layerHierarchyEditScript;
  }
  return nil;
}

@end
