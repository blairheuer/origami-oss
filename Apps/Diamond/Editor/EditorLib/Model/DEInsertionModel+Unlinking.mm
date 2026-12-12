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

#import "DEInsertionModel+Unlinking.h"

#import <tuple>

#import <DEReportObjC/DEReportObjC.h>
#import <EditorLib/DEInsertionModel+Mutations.h>
#import <EditorLib/DEInsertionModelMainLookup.h>
#import <EditorLib/DEModelController.h>
#import <EditorLib/DEResourceManager.h>
#import <Model/DEComponentAndValues+Unlinking.h>
#import <Model/DEComponentUnlinkInfo.h>
#import <Model/DEComponentUpgradeResult.h>
#import <Model/DEComponentUpgradeUtils.h>
#import <Model/DELayerHierarchy.h>
#import <Model/DEMainLookup.h>
#import <Model/DEModelUpgradeUtils.h>
#import <Model/DEPatchContainer+Upgrade.h>
#import <Model/DEPatchGraph.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPatchModel+Mutations.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEPortValueReader.h>
#import <Model/DEResourceInfo.h>
#import <Model/DIdentifierMutableDictionary.h>
#import <Utils/DESafeAccess.h>
#import <Utils/NSArray+DAdditions.h>
#import <Utils/NSDictionary+DAdditions.h>

struct unlinkResults {
  DEInsertionModel *insertionModel = nil;
  DEIdentifierMap fromOldComponentToNewComponent = nil;
};

@implementation DEInsertionModel (Unlinking)

/// For external components we need to make sure it matches the XOR scheme if we're about to unlink
/// As External components could come from an older file that hasn't been upgraded yet.
static DEComponentAndValues *upgradeExternalComponentForUnlinking(DEComponentAndValues *oldComponent)
{
  __block DEExternalComponent *newComponent = DESafeCastToClass(oldComponent, DEExternalComponent);
  if (!newComponent) {
    return oldComponent;
  }

  [newComponent enumerateAllDirectAndTransitiveDependencies:^DEExternalComponentDependencyTraversalNext(
                  DEExternalComponent *dep) {
    if (DEComponentUpgradeResult *result = upgradeAllInstancesOfComponentIfRequiredIn(newComponent.component,
                                                                                      dep.component.prototype,
                                                                                      nil,
                                                                                      nil,
                                                                                      nil,
                                                                                      newComponent.staticValues,
                                                                                      dep.component,
                                                                                      dep.staticValues,
                                                                                      nil, // No known ports to delete
                                                                                      nil // No changed virtual sublayer
                                                                                      )) {
      DIdentifierMutableDictionary<DEValue *> *allValues =
        [DIdentifierMutableDictionary mutableCopyOf:newComponent.staticValues];
      [allValues addEntriesFrom:result.portValuesToAdd];

      auto *componentAndValues = [[DEComponentAndValues alloc] initWithMain:result.upgradedRootPatch
                                                               staticValues:allValues.immutableCopy
                                                                  resources:newComponent.resources];

      newComponent = [[DEExternalComponent alloc] initWithContainer:componentAndValues
                                                 directDependencies:newComponent.directDependencies];
    }

    return DEExternalComponentDependencyTraversalKeepTraversing;
  }];

  return newComponent;
}

- (instancetype)unlinkComponents:(NSArray<DEComponentUnlinkInfo *> *)extraComponentUnlinkInfos
                       usingName:(nullable NSString *)name
                      mainLookup:(DEInsertionModelMainLookup *)insertionModelLookoup
               staticValueReader:(id<DEStaticPortValueReader>)valueReader
                 modelController:(DEModelController *)modelController
                 unlinkedPatches:(NSArray<DEPatchInstance *> **)outUnlinkedPatches
{
  DEInsertionModel *collectiveIM = self;
  NSMutableArray<DEComponentUnlinkInfo *> *updatedComponentUnlinkInfos = [extraComponentUnlinkInfos mutableCopy];
  DEIdentifierMap previousMap = nil;
  NSMutableArray<DEPatchInstance *> *unlinkedPatches = [NSMutableArray array];

  // Start with top level component, and step into the nested components
  for (NSUInteger i = 0; i < updatedComponentUnlinkInfos.count; i++) {
    DEComponentUnlinkInfo *currentUnlinkInfo = [updatedComponentUnlinkInfos objectAtIndex:i];
    NSString *newName = i == updatedComponentUnlinkInfos.count - 1 ? name : currentUnlinkInfo.instance.name;

    __block DEPatchContainer *containerToUnlinkIn = currentUnlinkInfo.containerToUnlinkIn;
    __block DEInsertionModel *imForPass = [modelController insertionModelForContainer:containerToUnlinkIn.identifier
                                                                         currentFocus:self.focus];

    // on every pass (except the first) the the container is a previously inserted component from last step
    [collectiveIM.insertedComponents enumerateKeysAndObjectsUsingBlock:^(NSString *_Nonnull key,
                                                                         DEComponentAndValues *_Nonnull obj,
                                                                         BOOL *_Nonnull stop) {
      if ([obj.component.editorData.unlinkedPrototype
            isEqualToString:currentUnlinkInfo.containerToUnlinkIn.prototype]) {
        containerToUnlinkIn = obj.component;
        imForPass = [DEInsertionModel modelWithPatch:containerToUnlinkIn
                                              values:obj.staticValues
                                 focusAfterInsertion:self.focus];
      }
    }];

    DEComponentInstance *newInstance = currentUnlinkInfo.instance;
    if (previousMap) {
      // since the previous pass unlinked the parent, it gave the instance a new identifier. Use the previousMap to find new ID
      auto a = previousMap(currentUnlinkInfo.instance.identifier);
      newInstance = DESafeCastToClass([imForPass.patch.patchGraph findPatchWithIdentifier:a], DEComponentInstance);
      if (newInstance == nil) {
        return self;
      }
    }

    insertionModelLookoup.insertionModel = collectiveIM;
    // unlink the patch
    auto unlinkResults = [imForPass _unlinkComponentInstance:newInstance
                                                    withName:newName
                                                  mainLookup:insertionModelLookoup
                                           staticValueReader:valueReader];
    imForPass = unlinkResults.insertionModel;
    previousMap = unlinkResults.fromOldComponentToNewComponent;

    // collect unlinked instances for analytics
    if (auto *const unlinkedPatch = [imForPass.patch.patchGraph findPatchWithIdentifier:newInstance.identifier]) {
      [unlinkedPatches addObject:unlinkedPatch];
    }

    BOOL avoidAddingPassContainer = imForPass.patch.identifier == collectiveIM.patch.identifier ||
      imForPass.patch.identifier == currentUnlinkInfo.containerToUnlinkIn.identifier;
    if (avoidAddingPassContainer) {
      collectiveIM = [DEInsertionModel
                   modelWithPatch:imForPass.patch
                           values:collectiveIM.values
                             ? [collectiveIM.values dictionaryByAddingDictionary:imForPass.values]
                             : imForPass.values
              focusAfterInsertion:imForPass.focus
                        resources:_combineArraysUnique(collectiveIM.resources, imForPass.resources)
                      canvasState:collectiveIM.canvasState
                     undoBehavior:collectiveIM.undoBehavior
        componentConflictBehavior:collectiveIM.componentConflictBehavior
               portValuesToRemove:_combineArraysUnique(collectiveIM.portValuesToRemove, imForPass.portValuesToRemove)
               insertedComponents:collectiveIM.insertedComponents
                 ? [collectiveIM.insertedComponents dictionaryByAddingDictionary:imForPass.insertedComponents]
                 : imForPass.insertedComponents
                changedComponents:collectiveIM.changedComponents
                  ? [collectiveIM.changedComponents dictionaryByAddingDictionary:imForPass.changedComponents]
                  : imForPass.changedComponents
        changedExternalComponents:collectiveIM.changedExternalComponents
          ? [collectiveIM.changedExternalComponents dictionaryByAddingDictionary:imForPass.changedExternalComponents]
          : imForPass.changedExternalComponents
                deletedComponents:collectiveIM.deletedComponents
                  ? [collectiveIM.deletedComponents setByAddingObjectsFromSet:imForPass.deletedComponents]
                  : imForPass.deletedComponents];
    } else {
      auto collectiveComponents = collectiveIM.insertedComponents ?: @{};
      auto imComponents = imForPass.insertedComponents ?: @{};
      collectiveIM = [DEInsertionModel
                   modelWithPatch:collectiveIM.patch
                           values:collectiveIM.values
                             ? [collectiveIM.values dictionaryByAddingDictionary:imForPass.values]
                             : imForPass.values
              focusAfterInsertion:imForPass.focus
                        resources:_combineArraysUnique(collectiveIM.resources, imForPass.resources)
                      canvasState:collectiveIM.canvasState
                     undoBehavior:collectiveIM.undoBehavior
        componentConflictBehavior:collectiveIM.componentConflictBehavior
               portValuesToRemove:_combineArraysUnique(collectiveIM.portValuesToRemove, imForPass.portValuesToRemove)
               insertedComponents:[[collectiveComponents dictionaryByAddingDictionary:imComponents]
                                    dictionaryByAddingDictionary:@{
                                      imForPass.patch.prototype : [self _componentAndValuesForComponent:imForPass.patch
                                                                                     withInsertionModel:imForPass]
                                    }]
                changedComponents:collectiveIM.changedComponents
                  ? [collectiveIM.changedComponents dictionaryByAddingDictionary:imForPass.changedComponents]
                  : imForPass.changedComponents
        changedExternalComponents:collectiveIM.changedExternalComponents
          ? [collectiveIM.changedExternalComponents dictionaryByAddingDictionary:imForPass.changedExternalComponents]
          : imForPass.changedExternalComponents
                deletedComponents:collectiveIM.deletedComponents
                  ? [collectiveIM.deletedComponents setByAddingObjectsFromSet:imForPass.deletedComponents]
                  : imForPass.deletedComponents];
    }
  }

  if (outUnlinkedPatches) {
    *outUnlinkedPatches = [unlinkedPatches copy];
  }

  return collectiveIM;
}

- (DEComponentAndValues *)_componentAndValuesForComponent:(DEComponent *)comp
                                       withInsertionModel:(DEInsertionModel *)insertionModel
{
  NSSet<NSNumber *> *resourceValues = nil;
  DIdentifierMutableDictionary *values =
    [DIdentifierMutableDictionary identifierDictionaryFromNSDictionary:insertionModel.values];
  DIdentifierMutableDictionary<DEResourceInfo *> *resources = [DIdentifierMutableDictionary new];

  DIdentifierDictionary<DEValue *> *staticValues =
    findAllStaticValues(comp, @{}, nil, values.immutableCopy, nil, &resourceValues);

  for (DEResourceInfo *resource in insertionModel.resources) {
    if ([resourceValues containsObject:@(resource.opaque)]) {
      resources[resource.opaque] = resource;
    }
  }

  return [[DEComponentAndValues alloc] initWithMain:comp staticValues:staticValues resources:[resources immutableCopy]];
}

- (unlinkResults)_unlinkComponentInstance:(DEComponentInstance *)instanceToUnlink
                                 withName:(nullable NSString *)name
                               mainLookup:(id<DEMainLookup>)mainLookup
                        staticValueReader:(id<DEStaticPortValueReader>)valueReader
{
  DEPatchContainer *currentContainer = self.patch;

  if (!currentContainer) {
    DEReportMustFix(@"Could not find container for instance with id '%llu' using extra info",
                    instanceToUnlink.identifier);
    return {};
  }

  if (!instanceToUnlink) {
    DEReportMustFix(@"Tried to unlink an instance with id '%llu' that couldn't be found or isn't a component instance",
                    instanceToUnlink.identifier);
    return {};
  }

  DEComponentAndValues *oldComponent = [mainLookup componentAndValuesForInstance:instanceToUnlink];
  if (!oldComponent) {
    DEReportMustFix(@"Could find the component with prototype '%@' when attempting to unlink",
                    instanceToUnlink.prototype);
    return {};
  }

  // First make sure the component is in good shape.
  oldComponent = upgradeExternalComponentForUnlinking(oldComponent);

  // Internally a virtual sublayer is backed by a special local component.
  // Because of that reason each component that contains a virtual sublayer it needs to also "unlink" that virtual sublayer component
  // to make sure two components don't share the same virtual sublayer.
  // This method is only required for Document Components. External Components have a slightly different handling.
  DEComponentAndValues *virtualSublayerComponent = nil;
  DEComponentInstance *sublayerInstance =
    DESafeCastToClass([oldComponent.component findVirtualSublayer], DEComponentInstance);
  if (sublayerInstance && !DESafeCastToClass(oldComponent, DEExternalComponent)) {
    auto oldVirtualSublayerComponent = [mainLookup componentAndValuesForInstance:sublayerInstance];
    auto unlinkedVirtualSublayer = [oldVirtualSublayerComponent copyForUnlinkingWithName:nil];

    oldComponent =
      [oldComponent upgradeAllComponentInstancesOfMain:unlinkedVirtualSublayer.originalComponent
                                                toMain:unlinkedVirtualSublayer.unlinkedComponent
                       portMappingFromOldMainToNewMain:unlinkedVirtualSublayer.identifierMapFromPreviousMainToNewMain
                                            mainLookup:mainLookup];

    virtualSublayerComponent = unlinkedVirtualSublayer.unlinkedComponent;
  }

  // We create a new component by unlinking from the old component. This new component becomes a document component.
  DECopyForUnlinkingResult *copyForUnlinkResult = [oldComponent copyForUnlinkingWithName:name];
  DEComponentAndValues *newComponent = copyForUnlinkResult.unlinkedComponent;
  DEIdentifierMap fromOldComponentToNewComponent = copyForUnlinkResult.identifierMapFromPreviousMainToNewMain;

  // Now we upgrade the instance to from the old component to the new component.
  DEComponentUpgradeResult *instanceUpgradeResult =
    [currentContainer upgradeComponentInstance:instanceToUnlink
                                      fromMain:oldComponent
                                        toMain:newComponent
               portMappingFromOldMainToNewMain:fromOldComponentToNewComponent
                               portValueReader:valueReader];

  currentContainer = instanceUpgradeResult.upgradedRootPatch;

  DEInsertionModel *im = [[[[self insertionModelWithPatch:currentContainer] addDocumentComponentMain:newComponent]
    addValues:instanceUpgradeResult.portValuesToAdd] addPortValuesToRemove:instanceUpgradeResult.portValuesToRemove];

  // Unlinking may generate several other document components (when unlinking an External Component that used private document components)
  // so we add any extra document components.
  for (DEComponentAndValues *newDocumentComponent in copyForUnlinkResult.dependenciesThatBecomeDocumentComponents
         .objectEnumerator) {
    im = [im addDocumentComponentMain:newDocumentComponent];
  }

  // Similarly to the previous call we need to add the new virtual sublayer component (if exist) as a local component.
  if (virtualSublayerComponent) {
    im = [im addDocumentComponentMain:virtualSublayerComponent];
  }

  // Unlinking may generate other External Components (when unlinking an instance of an External Component that uses other External Components)
  // so we add those too.
  NSMutableDictionary<NSString *, DEExternalComponent *> *changedExternalComponents =
    [[NSMutableDictionary alloc] initWithDictionary:im.changedExternalComponents];
  [changedExternalComponents addEntriesFromDictionary:copyForUnlinkResult.dependenciesThatBecomeExternalComponents];
  im = [im insertionModelWithChangedExternalComponents:[changedExternalComponents copy]];

  return {im, fromOldComponentToNewComponent};
}

static NSArray *_Nullable _combineArraysUnique(NSArray *_Nullable a, NSArray *_Nullable b)
{
  if (a == nil && b == nil) {
    return nil;
  } else if (a == nil) {
    return b;
  } else if (b == nil) {
    return a;
  } else {
    return [NSSet setWithArray:[a arrayByAddingObjectsFromArray:b]].allObjects;
  }
}

@end
