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

#import "DEComposition.h"

#import <DEReportObjC/DEReportObjC.h>
#import <Model/DComponentReference+Utils.h>
#import <Model/DComponentReferenceBuilder.h>
#import <Model/DECanvasEditorData+Utils.h>
#import <Model/DECanvasStateModel.h>
#import <Model/DECommonPatches.h>
#import <Model/DECommonPorts.h>
#import <Model/DELayer.h>
#import <Model/DELayerHierarchy.h>
#import <Model/DEModelUpgradeUtils.h>
#import <Model/DEPatchEditorData+Mutations.h>
#import <Model/DEPatchGraph.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPatchModel+Classifications.h>
#import <Model/DEPatchModel+Mutations.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEPatchModel+Utils.h>
#import <Model/DEPortModel.h>
#import <Model/DEValue.h>
#import <Model/NSNumber+DEIdentifier.h>
#import <ModelSupport/DEModelHash.h>
#import <Utils/DESafeAccess.h>
#import <Utils/NSArray+DAdditions.h>
#import <Utils/NSDictionary+DAdditions.h>
#import <Utils/NSSet+DAdditions.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DEComposition {
  NSArray<DECanvasStateModel *> *_cachedCanvasStateModels;
  DIdentifierDictionary<DEComponent *> *_cachedDocumentComponentsByID;
  NSSet<NSNumber *> *_cachedDocumentComponentIDs;
  DIdentifierDictionary<DEExternalComponent *> *_cachedExternalComponentsByID;
  NSDictionary<DComponentReference *, DEExternalComponent *> *_cachedExternalComponentsByComponentReference;
}

#pragma mark - Inititalizers

- (instancetype)initWithRoot:(DERoot *)root
    legacyDocumentComponents:(NSDictionary<NSString *, DEComponent *> *)legacyDocumentComponents
    legacyExternalComponents:(NSDictionary<NSString *, DEExternalComponent *> *)legacyExternalComponents
         componentSourceUUID:(DComponentReferenceSourceUUID *)componentSourceUUID
{
  DEReportMustFixIfNil(root, @"Expected `root` to be non-nil");
  DEReportMustFixIfNil(legacyDocumentComponents, @"Expected `legacyDocumentComponents` to be non-nil");
  DEReportMustFixIfNil(legacyExternalComponents, @"Expected `legacyExternalComponents` to be non-nil");
  DEReportMustFixIfNil(componentSourceUUID, @"Expected `componentSourceUUID` to be non-nil");
  if ((self = [super init])) {
    _root = [root copy];

    _legacyDocumentComponents = [legacyDocumentComponents copy];
    _documentComponents = [NSSet setWithArray:legacyDocumentComponents.allValues];
    DEReportMustFixIf(
      _documentComponents.count != legacyDocumentComponents.count,
      @"Set of document components contains fewer components, so somehow two document components are equal.");

    _legacyExternalComponents = [legacyExternalComponents copy];
    _externalComponents = [NSSet setWithArray:legacyExternalComponents.allValues];
    DEReportMustFixIf(
      _externalComponents.count != legacyExternalComponents.count,
      @"Set of external components contains fewer components, so somehow two external components are equal.");

    _componentSourceUUID = [componentSourceUUID copy];
  }

  return self;
}

- (id)copyWithZone:(nullable NSZone *)zone
{
  return self;
}

- (BOOL)isEqual:(id)object
{
  if (self == object) {
    return YES;
  }
  if (![object isKindOfClass:[DEComposition class]]) {
    return NO;
  }
  DEComposition *other = object;
  return DEModelObjectsEqual(_root, other->_root) &&
    DEModelObjectsEqual(_documentComponents, other->_documentComponents) &&
    DEModelObjectsEqual(_legacyDocumentComponents, other->_legacyDocumentComponents) &&
    DEModelObjectsEqual(_externalComponents, other->_externalComponents) &&
    DEModelObjectsEqual(_legacyExternalComponents, other->_legacyExternalComponents) &&
    DEModelObjectsEqual(_componentSourceUUID, other->_componentSourceUUID);
}

- (NSUInteger)hash
{
  NSUInteger hash = DEModelHashCombine(0, _root.hash);
  hash = DEModelHashCombine(hash, _documentComponents.hash);
  hash = DEModelHashCombine(hash, _legacyDocumentComponents.hash);
  hash = DEModelHashCombine(hash, _externalComponents.hash);
  hash = DEModelHashCombine(hash, _legacyExternalComponents.hash);
  return DEModelHashCombine(hash, _componentSourceUUID.hash);
}

- (NSString *)description
{
  return [NSString
    stringWithFormat:
      @"%@ - \n\t root: %@; \n\t documentComponents: %@; \n\t legacyDocumentComponents: %@; \n\t externalComponents: %@; \n\t legacyExternalComponents: %@; \n\t componentSourceUUID: %@; \n",
      [super description],
      _root,
      _documentComponents,
      _legacyDocumentComponents,
      _externalComponents,
      _legacyExternalComponents,
      _componentSourceUUID];
}

+ (instancetype)compositionWithRoot:(DERoot *)root
           legacyDocumentComponents:(NSDictionary<NSString *, DEComponent *> *)legacyDocumentComponents
{
  return [[self alloc] initWithRoot:root
           legacyDocumentComponents:legacyDocumentComponents
           legacyExternalComponents:@{}
                componentSourceUUID:[DComponentReferenceSourceUUID empty]];
}

+ (instancetype)compositionWithRoot:(DERoot *)root
{
  return [[self alloc] initWithRoot:root
           legacyDocumentComponents:@{}
           legacyExternalComponents:@{}
                componentSourceUUID:[DComponentReferenceSourceUUID empty]];
}

- (instancetype)compositionWithRoot:(DERoot *)root
{
  return [[DEComposition alloc] initWithRoot:root
                    legacyDocumentComponents:self.legacyDocumentComponents
                    legacyExternalComponents:self.legacyExternalComponents
                         componentSourceUUID:self.componentSourceUUID];
}

- (instancetype)compositionWithLegacyDocumentComponents:
  (NSDictionary<NSString *, DEComponent *> *)legacyDocumentComponents
{
  return [[DEComposition alloc] initWithRoot:self.root
                    legacyDocumentComponents:legacyDocumentComponents
                    legacyExternalComponents:self.legacyExternalComponents
                         componentSourceUUID:self.componentSourceUUID];
}

- (instancetype)compositionByFixingComponentOrderingInRoot
{
  NSOrderedSet<NSString *> *orderedComponents = self.root.editorData.documentComponentOrdering;

  NSMutableArray<NSString *> *componentsMissingFromOrdering = [NSMutableArray array];
  for (DEComponent *component in self.documentComponents) {
    if (!component.isLayer) {
      continue;
    }
    if (![orderedComponents containsObject:component.prototype]) {
      [componentsMissingFromOrdering addObject:component.prototype];
    }
  }

  NSMutableArray<NSString *> *componentsToBeRemovedFromOrdering = [NSMutableArray array];
  for (NSString *orderedComponent in orderedComponents) {
    DEComponent *main = [self documentComponentWithPrototype:orderedComponent];
    if (!main || !main.isLayer) {
      [componentsToBeRemovedFromOrdering addObject:orderedComponent];
    }
  }

  if (componentsMissingFromOrdering.count == 0 && componentsToBeRemovedFromOrdering.count == 0) {
    return self;
  }

  NSMutableOrderedSet<NSString *> *updatedOrderedComponents =
    [orderedComponents mutableCopy] ?: [NSMutableOrderedSet new];
  [updatedOrderedComponents removeObjectsInArray:componentsToBeRemovedFromOrdering];
  [updatedOrderedComponents addObjectsFromArray:componentsMissingFromOrdering];

  DERoot *updatedRoot = self.root;
  updatedRoot = [updatedRoot
    modelByApplyingEditorData:[updatedRoot.editorData withDocumentComponentOrdering:[updatedOrderedComponents copy]]];

  return [self compositionWithRoot:updatedRoot];
}

- (instancetype)compositionWithLegacyExternalComponents:
  (NSDictionary<NSString *, DEExternalComponent *> *)legacyExternalComponents
{
  return [[DEComposition alloc] initWithRoot:self.root
                    legacyDocumentComponents:self.legacyDocumentComponents
                    legacyExternalComponents:legacyExternalComponents
                         componentSourceUUID:self.componentSourceUUID];
}

- (instancetype)compositionWithComponentSourceUUID:(DComponentReferenceSourceUUID *)componentSourceUUID
{
  return [[DEComposition alloc] initWithRoot:self.root
                    legacyDocumentComponents:self.legacyDocumentComponents
                    legacyExternalComponents:self.legacyExternalComponents
                         componentSourceUUID:componentSourceUUID];
}

- (instancetype)compositionUpdatedPatchesNames:(std::unordered_set<DEIdentifier>)patchesToUpdate
                                       newName:(NSString *)newName
{
  DEComposition *composition = self.copy;

  // Update the patches in the root container first.
  DERoot *updatedRoot = nil;
  for (DEPatchInstance *patch in composition.root.patchGraph.patches) {
    if (patchesToUpdate.find(patch.identifier) != patchesToUpdate.end()) {
      DEPatchInstance *updatedPatch = [patch modelByChangingName:newName];
      if (!updatedRoot) {
        updatedRoot = composition.root.copy;
      }
      updatedRoot = [updatedRoot modelByReplacingPatch:patch withPatch:updatedPatch];
    }
  }

  // Update the composition if any changes were made to the root.
  if (updatedRoot) {
    composition = [composition compositionWithRoot:updatedRoot];
  }

  // Now update the other containers:
  NSMutableDictionary<NSString *, DEComponent *> *updatedComponents = nil;
  for (DEComponent *component in composition.documentComponents) {
    DEComponent *updatedContainer = nil;
    for (DEPatchInstance *patch in component.patchGraph.patches) {
      if (patchesToUpdate.find(patch.identifier) != patchesToUpdate.end()) {
        DEPatchInstance *updatedPatch = [patch modelByChangingName:newName];
        if (!updatedContainer) {
          updatedContainer = component.copy;
        }
        updatedContainer = [updatedContainer modelByReplacingPatch:patch withPatch:updatedPatch];
      }
    }

    if (updatedContainer) {
      if (!updatedComponents) {
        updatedComponents = [composition.legacyDocumentComponents mutableCopy];
      }
      [updatedComponents setObject:updatedContainer forKey:updatedContainer.prototype];
    }
  }

  // Update the composition if any changes were made to this container.
  if (updatedComponents) {
    composition = [composition compositionWithLegacyDocumentComponents:updatedComponents];
  }

  return composition;
}

#pragma mark - Utils

- (BOOL)isRoot:(DEIdentifier)identifier
{
  return (self.root.identifier == identifier);
}

- (NSSet<NSNumber *> *)documentComponentIDs
{
  if (_cachedDocumentComponentIDs == nil) {
    _cachedDocumentComponentIDs = [_documentComponents map:^NSNumber *_Nullable(DEComponent *component) {
      return @(component.identifier);
    }];
  }
  return _cachedDocumentComponentIDs;
}

#pragma mark - States

- (DEIdentifier)_renderRootIdentifierFor:(DEPatchInstance *)artboardInstance
{
  // Artboards are usually external components but they can be unlinked so the
  // main might be a document component.
  DEComponent *_Nullable artboardComponentMain =
    [self externalComponentWithPrototype:artboardInstance.prototype].component
    ?: [self documentComponentWithPrototype:artboardInstance.prototype];

  // If the artboard main is in cachedExternalComponents normalization is ON
  if (artboardComponentMain) {
    if (DEComponentInstance *componentInstance = DESafeCastToClass(artboardInstance, DEComponentInstance)) {
      return [artboardComponentMain sublayerContainerIdentifierInInstanceIfAny:componentInstance];
    }
    DEReportMustFix(@"We found an artboard instance with the wrong runtime type: %@", artboardInstance);
    return DEIdentifierInvalid;
  }
  return DEIdentifierInvalid;
}

- (NSArray<DECanvasStateModel *> *)_generateCanvasStates
{
  NSArray<DECanvasStateModel *> *canvasStates = [self.root.patchGraph.patches map:^id(DEPatchInstance *p) {
    if (!p.isArtboard) {
      return nil;
    }
    if (auto canvasEditorData = p.editorData.canvasEditorData) {
      return [DECanvasStateModel modelWithName:p.name
                                       stateID:canvasEditorData.identifier
                                     stateType:DECanvasStateTypeScreen
                                       patchID:p.identifier
                          renderRootIdentifier:[self _renderRootIdentifierFor:p]
                                 resizableSize:canvasEditorData.resizableSize
                              absolutePosition:canvasEditorData.position];
    }
    return nil;
  }];

  NSArray<DECanvasStateModel *> *componentsStates =
    [self.documentComponents map:^id(DEComponent *p) {
      // Do not add an artboard for a non-layer component.
      if (!p.isLayer || p.layerHierarchy.root.sublayers.count == 0) {
        return nil;
      }
      if (auto canvasEditorData = p.editorData.canvasEditorData) {
        const DEIdentifier mainComponentLayerID = p.layerHierarchy.root.sublayers.lastObject.identifier;

        return [DECanvasStateModel modelWithName:p.name
                                         stateID:canvasEditorData.identifier
                                       stateType:DECanvasStateTypeComponent
                                         patchID:p.identifier
                            renderRootIdentifier:mainComponentLayerID
                                   resizableSize:canvasEditorData.resizableSize
                                absolutePosition:canvasEditorData.position];
      }
      return nil;
    }].allObjects;

  return [canvasStates arrayByAddingObjectsFromArray:componentsStates];
}

- (NSArray<DECanvasStateModel *> *)canvasStates
{
  @synchronized(self) {
    if (_cachedCanvasStateModels == nil) {
      _cachedCanvasStateModels = [self _generateCanvasStates];
    }
  }
  return _cachedCanvasStateModels;
}

#pragma mark - Search

- (nullable DECanvasStateModel *)findCanvasState:(DEIdentifier)stateId
{
  return [self.canvasStates de_firstObjectPassingTest:^BOOL(DECanvasStateModel *obj, NSUInteger idx, BOOL *stop) {
    return obj.stateID == stateId;
  }];
}

- (nullable __kindof DEPatchContainer *)findContainer:(DEIdentifier)containerId
{
  if (containerId == self.root.identifier) {
    return self.root;
  } else {
    DEPatchContainer *container =
      [self documentComponentWithID:containerId] ?: [[[self externalComponentWithID:containerId] container] component];
    return container;
  }
}

- (nullable DEComponent *)documentComponentWithID:(DEIdentifier)documentComponentID
{
  if (_cachedDocumentComponentsByID == nil) {
    _cachedDocumentComponentsByID =
      [DIdentifierDictionary newUsingTemporaryMutableDictionary:^(DIdentifierMutableDictionary *scopedMutableDict) {
        for (DEComponent *const component in self.documentComponents) {
          scopedMutableDict[component.identifier] = component;
        }
      }];
  }
  return _cachedDocumentComponentsByID[documentComponentID];
}

- (nullable DEExternalComponent *)externalComponentWithID:(DEIdentifier)externalComponentID
{
  if (_cachedExternalComponentsByID == nil) {
    _cachedExternalComponentsByID =
      [DIdentifierDictionary newUsingTemporaryMutableDictionary:^(DIdentifierMutableDictionary *scopedMutableDict) {
        for (DEExternalComponent *const externalComponent in self.externalComponents) {
          scopedMutableDict[externalComponent.identifier] = externalComponent;
        }
      }];
  }
  return _cachedExternalComponentsByID[externalComponentID];
}

- (nullable DEExternalComponent *)externalComponentWithPrototype:(NSString *)prototype
{
  return prototype.length ? _legacyExternalComponents[prototype] : nil;
}

NS_INLINE DComponentReference *
_externalComponentReferenceSourceAndMainOnly(DComponentReference *const componentReference)
{
  return [[[[DComponentReferenceBuilder componentReferenceFromExistingComponentReference:componentReference]
    withVersionUUID:[DComponentReferenceVersionUUID empty]] withLegacyPrototype:nil] build];
}

- (nullable DEExternalComponent *)externalComponentWithSameMainComponentReference:
  (DComponentReference *)componentReference
{
  // NOTE: We map the component references to just be the source and main so that they will match
  // if isSameExternalComponentMain() would be true for the component references.
  if (_cachedExternalComponentsByComponentReference == nil) {
    NSMutableDictionary<DComponentReference *, DEExternalComponent *> *cache = [NSMutableDictionary new];
    for (DEExternalComponent *const externalComponent in self.externalComponents) {
      auto *const storageKey = _externalComponentReferenceSourceAndMainOnly(externalComponent.componentReference);
      cache[storageKey] = externalComponent;
    }
    _cachedExternalComponentsByComponentReference = [cache copy];
  }
  // Since we remove some information for the lookup, first make sure that this is in fact an
  // external component so we avoid any false matches (which shouldn't happen but why not make sure).
  if (!componentReference.isExternalComponent) {
    return nil;
  }
  auto *const lookupKey = _externalComponentReferenceSourceAndMainOnly(componentReference);
  return _cachedExternalComponentsByComponentReference[lookupKey];
}

- (nullable DEComponent *)documentComponentWithPrototype:(NSString *)prototype
{
  DEComponent *component = nil;
  if (prototype.length == 0) {
    return nil;
  } else if ([self.root.prototype isEqualToString:prototype]) {
    // in old exported components the main component is stored in self.root
    component = DESafeCastToClass(self.root, DEComponent);
  } else {
    component = _legacyDocumentComponents[prototype];
  }
  return component;
}

- (BOOL)hasDocumentComponentWithPrototype:(NSString *)prototype
{
  return [self documentComponentWithPrototype:prototype] != nil;
}

- (BOOL)componentNameIsAvailable:(NSString *)name patchType:(DEPatchType)patchType
{
  for (DEComponent *documentComponent in self.documentComponents) {
    if (documentComponent.type == patchType && [documentComponent.name isEqualToString:name]) {
      return NO;
    }
  }
  return YES;
}

- (NSDictionary<NSString *, NSNumber *> *)countInstancesOfMainComponents:(NSSet<DEComponent *> *)mainComponents
{
  // Initialize counts at zero and those are the only ones we will fill.
  NSMutableDictionary<NSString *, NSNumber *> *instanceCounts =
    [[NSMutableDictionary alloc] initWithCapacity:mainComponents.count];
  for (const DEComponent *const mainComponent in mainComponents) {
    instanceCounts[mainComponent.prototype] = @0;
  }

  // Count instances in root.
  for (const DEPatchInstance *const patchInstance in self.root.patchGraph.patches) {
    if (const NSNumber *const instanceCount = instanceCounts[patchInstance.prototype]; instanceCount != nil) {
      instanceCounts[patchInstance.prototype] = @(instanceCount.unsignedIntegerValue + 1);
    }
  }

  // Count instances in each component.
  for (const DEComponent *const documentComponent in self.documentComponents) {
    for (const DEPatchInstance *const patchInstance in documentComponent.patchGraph.patches) {
      if (const NSNumber *const instanceCount = instanceCounts[patchInstance.prototype]; instanceCount != nil) {
        instanceCounts[patchInstance.prototype] = @(instanceCount.unsignedIntegerValue + 1);
      }
    }
  }

  return instanceCounts;
}

- (NSDictionary<NSString *, DEExternalComponent *> *)externalComponentsWithInstances
{
  // Get instance counts for all the components.
  auto *const mainComponents = [self.externalComponents map:^id _Nullable(DEExternalComponent *externalComponent) {
    return externalComponent.component;
  }];
  const auto *const instanceCounts = [self countInstancesOfMainComponents:mainComponents];

  // Return a map of external components, only including the ones that had any instances.
  return [self.externalComponents.allObjects
    indexBy:^id<NSCopying> _Nullable(DEExternalComponent *_Nonnull externalComponent) {
      NSString *const externalComponentPrototype = externalComponent.prototype;
      if (instanceCounts[externalComponentPrototype].unsignedIntegerValue) {
        return externalComponentPrototype;
      }
      return nil;
    }];
}

- (nullable DEComponentAndValues *)
  documentComponentAndValuesForPrototype:(NSString *)prototype
                       changedPortValues:(NSDictionary<NSNumber *, DEValue *> *)changedPortValues
                      portValuesToRemove:(nullable NSSet<NSNumber *> *)portValuesToRemove
             basePortValuesBeforeChanges:(DIdentifierDictionary<DEValue *> *)basePortValuesBeforeChanges
                         resourceHandler:(DEResourceInfo * (^)(DEIdentifier resourceId))resourceFinder
{
  DEComponent *component = [self documentComponentWithPrototype:prototype];

  if (!component && DEPatchPrototypeIsVirtualSublayer(prototype)) {
    DEExternalComponent *externalComponent = [self externalComponentWithPrototype:prototype];
    if (externalComponent) {
      component = externalComponent.component;
    }
  }

  if (component) {
    NSSet<NSNumber *> *resourceValues = nil;
    DIdentifierDictionary<DEValue *> *staticValues = findAllStaticValues(
      component, changedPortValues, portValuesToRemove, basePortValuesBeforeChanges, nil, &resourceValues);

    DIdentifierDictionary<DEResourceInfo *> *resources = [DIdentifierDictionary
      newUsingTemporaryMutableDictionary:^(DIdentifierMutableDictionary *_Nonnull scopedMutableDict) {
        for (NSNumber *resourceValue in resourceValues.objectEnumerator) {
          DEIdentifier resourceOpaque = resourceValue.deIdentifierValue;
          if (resourceOpaque) {
            scopedMutableDict[resourceOpaque] = resourceFinder(resourceOpaque);
          }
        }
      }];

    return [[DEComponentAndValues alloc] initWithMain:component staticValues:staticValues resources:resources];
  }
  return nil;
}

- (void)_collectDependenciesOf:(DEComponent *)mainComponent
                     localDeps:(NSMutableDictionary<NSString *, DEComponent *> *)localDeps
                  externalDeps:(NSMutableDictionary<NSString *, DEExternalComponent *> *)externalDeps
{
  for (NSString *depPrototype in mainComponent.prototypesOfDirectComponentDependencies) {
    if (localDeps[depPrototype] || externalDeps[depPrototype]) {
      continue;
    }
    if (DEComponent *localDep = [self documentComponentWithPrototype:depPrototype]) {
      localDeps[depPrototype] = localDep;
      [self _collectDependenciesOf:localDep localDeps:localDeps externalDeps:externalDeps];
    } else if (DEExternalComponent *externalDep = [self externalComponentWithPrototype:depPrototype]) {
      externalDeps[depPrototype] = externalDep;
    }
  }
}

- (void)collectDirectAndTransitiveDependenciesOfComponent:(DEComponent *)component
                                        localDependencies:(NSDictionary<NSString *, DEComponent *> *_Nullable *_Nonnull)
                                                            outLocalDependencies
                                     externalDependencies:
                                       (NSDictionary<NSString *, DEExternalComponent *> *_Nullable *_Nonnull)
                                         outExternalDependencies
{
  if (!outLocalDependencies || !outExternalDependencies) {
    DEReportMustFix(@"You must pass both outLocalDependencies and outExternalDependencies");
    return;
  }

  NSMutableDictionary<NSString *, DEComponent *> *localDeps = [NSMutableDictionary dictionary];
  NSMutableDictionary<NSString *, DEExternalComponent *> *externalDeps = [NSMutableDictionary dictionary];

  [self _collectDependenciesOf:component localDeps:localDeps externalDeps:externalDeps];

  *outLocalDependencies = [localDeps copy];
  *outExternalDependencies = [externalDeps copy];
}

- (void)collectDirectAndTransitiveDependenciesOfComponentWithPrototype:(NSString *)prototype
                                                     localDependencies:
                                                       (NSDictionary<NSString *, DEComponent *> **)outLocalDependencies
                                                  externalDependencies:
                                                    (NSDictionary<NSString *, DEExternalComponent *> **)
                                                      outExternalDependencies
{
  DEComponent *mainComponent = [self documentComponentWithPrototype:prototype];
  if (!mainComponent) {
    DEReportMustFix(@"This composition doesn't have a component with prototype %@", prototype);
    return;
  }

  [self collectDirectAndTransitiveDependenciesOfComponent:mainComponent
                                        localDependencies:outLocalDependencies
                                     externalDependencies:outExternalDependencies];
}

- (nullable NSString *)proposedComponentNameWithSelection:(NSArray<NSNumber *> *)selection
                                              onContainer:(DEIdentifier)containerId
{
  // By now we can only give a suggestion if only one patch is selected, otherwise we return nil.
  if (selection.count != 1) {
    return nil;
  }

  auto container = [self findContainer:containerId];
  auto patch = [container findPatchWithIdentifier:selection.firstObject.deIdentifierValue];
  return patch.name;
}

- (void)traverseAllInstances:(DETraverseContainerOptions)options
               traverseBlock:(void(NS_NOESCAPE ^)(DEPatchContainer *container,
                                                  DEPatchInstance *instance,
                                                  DEContainerType containerType))traverseBlock
{
  if (options & DETraverseContainerDocumentComponents) {
    for (DEPatchContainer *container in self.documentComponents) {
      for (DEPatchInstance *instance in container.patchGraph.patches) {
        traverseBlock(container, instance, DEContainerTypeDocumentComponent);
      }
    }
  }

  if (options & DETraverseContainerExternalComponents) {
    for (DEExternalComponent *const externalComponentMain in self.externalComponents) {
      for (DEPatchInstance *instance in externalComponentMain.component.patchGraph.patches) {
        traverseBlock(externalComponentMain.component, instance, DEContainerTypeExternalComponent);
      }
    }
  }

  if (options & DETraverseContainerRoot) {
    for (DEPatchInstance *instance in self.root.patchGraph.patches) {
      traverseBlock(self.root, instance, DEContainerTypeRoot);
    }
  }
}

static BOOL
_hasDependencyHelper(DEComponent *component, NSString *prototype, NSDictionary<NSString *, DEComponent *> *components)
{
  if ([component.prototype isEqualToString:prototype]) {
    return YES;
  }
  for (DEPatchInstance *instance in component.patchGraph.patches) {
    if (instance.isLocalComponent) {
      if (_hasDependencyHelper(components[instance.prototype], prototype, components)) {
        return YES;
      }
    }
  }
  return NO;
}

- (BOOL)component:(DEComponent *)component hasDependencyOnComponent:(DEComponent *)depComponent
{
  return _hasDependencyHelper(component, depComponent.prototype, _legacyDocumentComponents);
}

- (NSArray<NSString *> *)componentPrototypesInDependencyOrder
{
  // Create a dictionary with all document and cached external components to order.
  NSMutableSet<NSString *> *externalComponentPrototypes = [NSMutableSet new];
  NSMutableDictionary<NSString *, DEComponent *> *allComponents = [_legacyDocumentComponents mutableCopy];
  for (DEExternalComponent *const externalComponent in self.externalComponents) {
    NSString *const prototype = externalComponent.prototype;
    [externalComponentPrototypes addObject:prototype];
    allComponents[prototype] = externalComponent.container.component;
  }

  // Order the components.
  NSArray<NSString *> *orderedComponents =
    [allComponents orderDictionaryKeysByDependencies:^NSArray<NSString *> *(DEComponent *component) {
      if ([externalComponentPrototypes containsObject:component.prototype]) {
        // We do not care about internal dependencies of external components.
        return @[];
      } else {
        // Return direct dependencies of document components.
        return component.prototypesOfDirectComponentDependencies.allObjects;
      }
    }];

  return orderedComponents;
}

- (nullable DEComponent *)virtualSublayerMainForComponentPrototype:(NSString *)prototype
{
  // We have to find the virtual sublayer main differently if this is a document or external component.
  if (DEComponent *documentComponent = [self documentComponentWithPrototype:prototype]) {
    // If this is a document component, then we can find the virtual sublayer in the document components.
    if (DEPatchInstance *virtualSublayerInstance = [documentComponent findVirtualSublayer]) {
      return [self documentComponentWithPrototype:virtualSublayerInstance.prototype];
    }
  } else if (DEExternalComponent *externalComponent = [self externalComponentWithPrototype:prototype]) {
    // If this is an external component, then we have to find the virtual sublayer inside its dependencies.
    if (DEPatchInstance *virtualSublayerInstance = [externalComponent.container.component findVirtualSublayer]) {
      return externalComponent.directDependencies[virtualSublayerInstance.prototype].container.component;
    }
  }
  return nil;
}

@end

NS_ASSUME_NONNULL_END
