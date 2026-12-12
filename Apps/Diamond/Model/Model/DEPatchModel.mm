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

#import "DEPatchModel.h"

#import <DEReportObjC/DEReportObjC.h>
#import <Model/DComponentReference+Mutations.h>
#import <Model/DComponentReference+Utils.h>
#import <Model/DECommonPatches.h>
#import <Model/DECommonPorts.h>
#import <Model/DEConnectionModel.h>
#import <Model/DEModelUpgradeUtils.h>
#import <Model/DEPatchEditorData.h>
#import <Model/DEPatchEditorData+Mutations.h>
#import <Model/DEPatchEditorData+Utils.h>
#import <Model/DEPatchGraph.h>
#import <Model/DEPatchModel+Classifications.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEPatchModel+Utils.h>
#import <Model/DEPortModel.h>
#import <Model/DEPortModel+CopyingByRemappingIdentifiers.h>
#import <ModelSupport/DEModelHash.h>
#import <DiamondPreferences/DEPreferences.h>
#import <Utils/NSArray+DAdditions.h>
#import <Utils/NSDictionary+DAdditions.h>

#import "DELayerHierarchy.h"

NS_ASSUME_NONNULL_BEGIN

@implementation DEPatchModel

- (instancetype)initWithIdentifier:(DEIdentifier)identifier
                           builtin:(DEIdentifier)builtin
                         prototype:(NSString *)prototype
                componentReference:(DComponentReference *)componentReference
                              type:(DEPatchType)type
                              name:(NSString *)name
                            inputs:(NSArray<DEPortModel *> *)inputs
                           outputs:(NSArray<DEPortModel *> *)outputs
                        patchGraph:(nullable DEPatchGraph *)patchGraph
                    layerHierarchy:(nullable DELayerHierarchy *)layerHierarchy
                        editorData:(nullable DEPatchEditorData *)editorData
               replaceableBuiltins:(nullable NSArray<NSString *> *)replaceableBuiltins
                  isPatchEphemeral:(BOOL)isPatchEphemeral
{
  if ((self = [super init])) {
    _identifier = identifier;
    _builtin = builtin;
    _prototype = [prototype copy];
    _componentReference = [componentReference copy];
    _type = type;
    _name = [name copy];
    _inputs = [inputs copy];
    _outputs = [outputs copy];
    _patchGraph = [patchGraph copy] ?: [DEPatchGraph empty];
    _layerHierarchy = [layerHierarchy copy];
    _editorData = [editorData copy];
    _replaceableBuiltins = [replaceableBuiltins copy];
    _isPatchEphemeral = isPatchEphemeral;
  }

#if DEBUG
  DEReportMustFixIf(
    [self isMemberOfClass:[DEPatchModel class]],
    @"You can't instantiate DEPatchModel directly anymore. Please instantiate the approapriate concrete type");
#endif

  return self;
}

- (NSArray<DEPatchModel *> *)subpatches
{
  return _patchGraph.patches;
}

- (NSArray<DEConnectionModel *> *)connections
{
  return _patchGraph.connections;
}

- (BOOL)isEqual:(id)object
{
  if (self == object) {
    return YES;
  }
  if (![object isKindOfClass:[DEPatchModel class]]) {
    return NO;
  }

  return [self isEqualToPatchModel:object];
}

- (BOOL)isEqualToPatchModel:(DEPatchModel *)other
{
  return other && _identifier == other->_identifier && _builtin == other->_builtin && _type == other->_type &&
    _isPatchEphemeral == other->_isPatchEphemeral &&
    (_prototype == other->_prototype || [_prototype isEqualToString:other->_prototype]) &&
    (_name == other->_name || [_name isEqualToString:other->_name]) &&
    (_inputs == other->_inputs || [_inputs isEqualToArray:other->_inputs]) &&
    (_outputs == other->_outputs || [_outputs isEqualToArray:other->_outputs]) &&
    (_patchGraph == other->_patchGraph || [_patchGraph isEqual:other->_patchGraph]) &&
    (_layerHierarchy == other->_layerHierarchy || [_layerHierarchy isEqual:other->_layerHierarchy]) &&
    (_editorData == other->_editorData || [_editorData isEqual:other->_editorData]) &&
    (_replaceableBuiltins == other->_replaceableBuiltins ||
     [_replaceableBuiltins isEqualToArray:other->_replaceableBuiltins]);
}

- (NSUInteger)hash
{
  // Most of the time, the identifier is unique and is enough to uniquely bucket patches in a set. If two patches have the same ID but have been
  // updated to have different subpatches or something then they'll collide and need to run isEqual to determine equality. If we have
  // to do that anyways later then no need to pay that cost now in the hashing function.
  return _identifier;
}

- (id)copyWithZone:(NSZone *_Nullable)zone
{
  return self;
}

- (NSString *)description
{
  return [NSString stringWithFormat:@"<%@ %p identifier:%llu name:%@ prototype:%@>",
                                    self.class,
                                    self,
                                    self.identifier,
                                    self.name,
                                    self.prototype];
}

static NSArray *portsByMappingIdentifiers(NSArray<DEPortModel *> *ports, DEIdentifierMap map)
{
  return [ports map:^DEPortModel *(DEPortModel *port) {
    return [port copyByApplyingIdentifierMap:map];
  }];
}

/**
TODO: This is declared on DEPatchContainer and DEPatchInstance, but implemented on DEPatchModel for now
until we are certain the classes at runtime are correct.
*/
- (instancetype)copyByApplyingIdentifierMap:(DEIdentifierMap)map
{
  DEPatchModel *patch = [[[self class] alloc] initWithIdentifier:map(self.identifier)
                                                         builtin:self.builtin
                                                       prototype:self.prototype
                                              componentReference:self.componentReference
                                                            type:self.type
                                                            name:self.name
                                                          inputs:portsByMappingIdentifiers(self.inputs, map)
                                                         outputs:portsByMappingIdentifiers(self.outputs, map)
                                                      patchGraph:[self.patchGraph copyByApplyingIdentifierMap:map]
                                                  layerHierarchy:[self.layerHierarchy copyByApplyingIdentifierMap:map]
                                                      editorData:[self.editorData copyByApplyingIdentifierMap:map]
                                             replaceableBuiltins:self.replaceableBuiltins
                                                isPatchEphemeral:self.isPatchEphemeral];

  return patch;
}

- (NSArray<DEPatchInstance *> *)findAllInstancesOfMain:(id<DEPatchMain>)main
{
  return [self.patchGraph findAllInstancesOfMain:main];
}

+ (instancetype)modelWithIdentifier:(DEIdentifier)identifier
                            builtin:(DEIdentifier)builtin
                          prototype:(NSString *)prototype
                 componentReference:(DComponentReference *)componentReference
                               type:(DEPatchType)type
                               name:(NSString *)name
                             inputs:(NSArray<DEPortModel *> *)inputs
                            outputs:(NSArray<DEPortModel *> *)outputs
                         patchGraph:(nullable DEPatchGraph *)patchGraph
                     layerHierarchy:(nullable DELayerHierarchy *)layerHierarchy
                         editorData:(nullable DEPatchEditorData *)editorData
                replaceableBuiltins:(nullable NSArray<NSString *> *)replaceableBuiltins
                   isPatchEphemeral:(BOOL)isPatchEphemeral
{
  return [[self alloc] initWithIdentifier:identifier
                                  builtin:builtin
                                prototype:prototype
                       componentReference:componentReference
                                     type:type
                                     name:name ?: defaultPatchTitle
                                   inputs:inputs ?: @[]
                                  outputs:outputs ?: @[]
                               patchGraph:patchGraph ?: [DEPatchGraph empty]
                           layerHierarchy:layerHierarchy
                               editorData:editorData
                      replaceableBuiltins:replaceableBuiltins ?: @[]
                         isPatchEphemeral:isPatchEphemeral];
}

@end

@implementation DEPatchContainer

- (BOOL)isRoot
{
  return NO; // Only the DERoot subclass returns YES.
}

- (NSString *)description
{
  return [NSString stringWithFormat:@"<%@ %p identifier:%llu name:%@ prototype:%@ patchGraph:%@>",
                                    self.class,
                                    self,
                                    self.identifier,
                                    self.name,
                                    self.prototype,
                                    self.patchGraph];
}

/**
TODO: This is declared on DEPatchContainer, but implemented on DEPatchModel for now
until we are certain the classes at runtime are correct.
*/
- (instancetype)copyByApplyingIdentifierMap:(DEIdentifierMap)map
{
  return [super copyByApplyingIdentifierMap:map];
}

- (NSArray<DEPatchInstance *> *)findAllInstancesOfMain:(id<DEPatchMain>)main
{
  return [super findAllInstancesOfMain:main];
}

- (NSSet<NSString *> *)prototypesOfDirectComponentDependencies
{
  return [self.patchGraph.patches mapToSet:^NSString *(DEPatchInstance *instance) {
    if (instance.isComponent) {
      return instance.prototype;
    }
    return nil;
  }];
}

@end

@implementation DEPatchInstance

@dynamic layerHierarchy, patchGraph, subpatches, connections, inputs, outputs, replaceableBuiltins;

/**
TODO: This is declared on DEPatchInstance, but implemented on DEPatchModel for now
until we are certain the classes at runtime are correct.
*/
- (instancetype)copyByApplyingIdentifierMap:(DEIdentifierMap)map
{
  return [super copyByApplyingIdentifierMap:map];
}

@end

@implementation DERoot
@dynamic inputs, outputs, componentReference;

+ (instancetype)rootWithIdentifier:(DEIdentifier)identifier
                        patchGraph:(nullable DEPatchGraph *)patchGraph
                    layerHierarchy:(nullable DELayerHierarchy *)layerHierarchy
{
  return [self modelWithIdentifier:identifier
                           builtin:(DEIdentifier)diamond::engine::Builtin::DO_NOTHING
                         prototype:@""
                componentReference:[DComponentReference emptyBecauseNotAComponent]
                              type:DEPatchTypeNormal
                              name:@"root"
                            inputs:@[]
                           outputs:@[]
                        patchGraph:patchGraph ?: [DEPatchGraph empty]
                    layerHierarchy:layerHierarchy ?: [DELayerHierarchy empty]
                        editorData:[DEPatchEditorData emptyRootEditorData]
               replaceableBuiltins:nil
                  isPatchEphemeral:NO];
}

- (BOOL)isRoot
{
  return YES; // "I am root!"
}

@end

@implementation DEComponent

+ (NSString *)generateComponentPrototypeWithIdentifier:(DEIdentifier)identifier
{
  return [NSString stringWithFormat:@"%@.%llu", DEPatchPrototypeLocalComponentPrefix, identifier];
}

+ (NSString *)generateVirtualSublayerPrototypeWithIdentifier:(DEIdentifier)identifier
{
  return [NSString stringWithFormat:@"%@.%llu", DEPatchPrototypeVirtualSublayerPrefix, identifier];
}

+ (instancetype)virtualSublayerComponent
{
  const DEIdentifier identifier = DEIdentifierCreate();
  id virtualSublayerComponent =
    [[self class] modelWithIdentifier:identifier
                              builtin:(DEIdentifier)diamond::engine::Builtin::LAYER
                            prototype:[[self class] generateVirtualSublayerPrototypeWithIdentifier:identifier]
                   componentReference:[DComponentReference emptyButShouldBeComponentMain]
                                 type:DEPatchTypeLayer
                                 name:@"Virtual Sublayer"
                               inputs:@[]
                              outputs:@[]
                           patchGraph:[DEPatchGraph empty]
                       layerHierarchy:nil
                           editorData:nil
                  replaceableBuiltins:nil
                     isPatchEphemeral:NO];
  return virtualSublayerComponent;
}

- (DEComponentInstance *)newInstanceWithIdentifier:(DEIdentifier)instanceIdentifier
{
  DEIdentifierMap map = DEIdentifierMapForCopyingMainComponentToInstance(instanceIdentifier, self.identifier);

  DComponentReference *const componentReference = self.componentReference.isEmpty
    ? [DComponentReference emptyForOldExternalComponentThatWillBeAddedOnInsertion]
    : [self.componentReference componentReferenceForInstanceOfMain];

  // TODO: Call the designated initializer of DEComponentInstance once it stops being
  // a subclass of DEPatchModel
  DEComponentInstance *instance =
    [[DEComponentInstance alloc] initWithIdentifier:map(self.identifier)
                                            builtin:self.builtin
                                          prototype:self.prototype
                                 componentReference:componentReference
                                               type:self.type
                                               name:self.name
                                             inputs:portsByMappingIdentifiers(self.inputs, map)
                                            outputs:portsByMappingIdentifiers(self.outputs, map)
                                         patchGraph:nil
                                     layerHierarchy:nil
                                         editorData:[self.editorData copyByApplyingIdentifierMap:map]
                                replaceableBuiltins:self.replaceableBuiltins
                                   isPatchEphemeral:self.isPatchEphemeral];
  return instance;
}

- (BOOL)isLocalComponent
{
  return DEPatchPrototypeLocalComponent(self.prototype);
}

- (BOOL)isVirtualLayerComponent
{
  return DEPatchPrototypeIsVirtualSublayer(self.prototype);
}

- (DEIdentifier)sublayerContainerIdentifierInInstanceIfAny:(DEComponentInstance *)instance
{
  if (!instance || ![self.prototype isEqualToString:instance.prototype]) {
    DEReportMustFix(@"The given instance is not an instance of this component");
    return DEIdentifierInvalid;
  }
  DEIdentifierMap identifierMap =
    DEIdentifierMapForCopyingMainComponentToInstance(instance.identifier, self.identifier);
  DEPatchInstance *sublayerContainer = [self findSublayerContainer];
  return sublayerContainer ? identifierMap(sublayerContainer.identifier) : DEIdentifierInvalid;
}

@end

@implementation DEBuiltin
@dynamic layerHierarchy, patchGraph, subpatches, connections, componentReference;

- (DEBuiltinInstance *)newInstanceWithIdentifier:(DEIdentifier)instanceIdentifier
{
  DEIdentifierMap map = DEIdentifierMapForCopyingMainComponentToInstance(instanceIdentifier, self.identifier);

  // TODO: Call the designated initializer of DEComponentInstance once it stops being
  // a subclass of DEPatchModel
  DEBuiltinInstance *instance =
    [[DEBuiltinInstance alloc] initWithIdentifier:map(self.identifier)
                                          builtin:self.builtin
                                        prototype:self.prototype
                               componentReference:[DComponentReference emptyBecauseNotAComponent]
                                             type:self.type
                                             name:self.name
                                           inputs:portsByMappingIdentifiers(self.inputs, map)
                                          outputs:portsByMappingIdentifiers(self.outputs, map)
                                       patchGraph:nil
                                   layerHierarchy:nil
                                       editorData:[self.editorData copyByApplyingIdentifierMap:map]
                              replaceableBuiltins:self.replaceableBuiltins
                                 isPatchEphemeral:self.isPatchEphemeral];
  return instance;
}

- (DIdentifierDictionary<DEValue *> *)staticValuesForInstance:(DEIdentifier)instanceID
{
  // No static values inside a Builtin
  return [DIdentifierDictionary new];
}

@end

@implementation DEComponentInstance
@dynamic layerHierarchy, patchGraph, subpatches, connections, inputs, outputs, replaceableBuiltins;
@end

@implementation DEBuiltinInstance
@dynamic layerHierarchy, patchGraph, subpatches, connections, inputs, outputs, replaceableBuiltins, componentReference;
@end

@implementation DEComponentAndValues

- (instancetype)initWithMain:(DEComponent *)main
                staticValues:(DIdentifierDictionary<DEValue *> *)staticValues
                   resources:(nullable DIdentifierDictionary<DEResourceInfo *> *)resources
{
  DEReportMustFixIfNil(main, @"Expected `main` to be non-nil");
  DEReportMustFixIfNil(staticValues, @"Expected `staticValues` to be non-nil");
  self = [super init];
  if (self) {
    _component = [main copy];
    _staticValues = [staticValues copy];
    _resources = [resources copy];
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
  if (![object isMemberOfClass:[DEComponentAndValues class]]) {
    return NO;
  }
  DEComponentAndValues *other = object;
  return DEModelObjectsEqual(_component, other->_component) &&
    DEModelObjectsEqual(_staticValues, other->_staticValues) && DEModelObjectsEqual(_resources, other->_resources);
}

- (NSUInteger)hash
{
  NSUInteger hash = DEModelHashCombine(0, _component.hash);
  hash = DEModelHashCombine(hash, _staticValues.hash);
  return DEModelHashCombine(hash, _resources.hash);
}

- (NSString *)description
{
  return [NSString stringWithFormat:@"%@ - \n\t component: %@; \n\t staticValues: %@; \n\t resources: %@; \n",
                                    [super description],
                                    _component,
                                    _staticValues,
                                    _resources];
}

- (DEIdentifier)identifier
{
  return _component.identifier;
}

- (NSString *)prototype
{
  return _component.prototype;
}

- (DComponentReference *)componentReference
{
  return _component.componentReference;
}

- (DEPatchType)type
{
  return _component.type;
}

- (NSString *)name
{
  return _component.name;
}

- (NSArray<DEPortModel *> *)inputs
{
  return _component.inputs;
}

- (NSArray<DEPortModel *> *)outputs
{
  return _component.outputs;
}

- (DEPatchEditorData *)editorData
{
  return _component.editorData;
}

- (nullable NSArray<NSString *> *)replaceableBuiltins
{
  return _component.replaceableBuiltins;
}

- (BOOL)isPatchEphemeral
{
  return _component.isPatchEphemeral;
}

- (DEComponentInstance *)newInstanceWithIdentifier:(DEIdentifier)instanceIdentifier
{
  return [_component newInstanceWithIdentifier:instanceIdentifier];
}

- (DIdentifierDictionary<DEValue *> *)staticValuesForInstance:(DEIdentifier)instanceID
{
  return remapPortValuesWithPreviousPatchGraph(
    self.staticValues,
    _component.patchGraph,
    DEIdentifierMapForCopyingMainComponentToInstance(instanceID, _component.identifier),
    self.identifier, // Keep any layer values referencing the main...
    self.identifier // as references to the main.
  );
}

- (BOOL)isLocalComponent
{
  return _component.isLocalComponent;
}

- (BOOL)isVirtualLayerComponent
{
  return _component.isVirtualLayerComponent;
}

- (NSSet<NSString *> *)prototypesOfDirectComponentDependencies
{
  return _component.prototypesOfDirectComponentDependencies;
}

- (DEIdentifier)sublayerContainerIdentifierInInstanceIfAny:(DEComponentInstance *)instance
{
  return [_component sublayerContainerIdentifierInInstanceIfAny:instance];
}

- (BOOL)canContainChildLayers
{
  return self.type == DEPatchTypeLayer && ([_component findSublayerContainer] != nil);
}

@end

@implementation DEExternalComponent

- (instancetype)initWithContainer:(DEComponentAndValues *)container
               directDependencies:(NSDictionary<NSString *, DEExternalComponent *> *)directDependencies
{
  DEReportMustFixIfNil(container, @"Expected `container` to be non-nil");
  DEReportMustFixIfNil(directDependencies, @"Expected `directDependencies` to be non-nil");
  self = [super initWithMain:container.component staticValues:container.staticValues resources:container.resources];
  if (self) {
    _container = [container copy];
    _directDependencies = [directDependencies copy];
  }
  return self;
}

static NSDictionary<NSString *, DEExternalComponent *> *
_directDepsFor(DEComponentAndValues *main,
               NSDictionary<NSString *, DEComponentAndValues *> *localDependencies,
               NSMutableDictionary<NSString *, DEExternalComponent *> *convertedSoFar)
{
  if (localDependencies.count == 0 && convertedSoFar.count == 0) {
    return @ {};
  }
  NSMutableDictionary<NSString *, DEExternalComponent *> *directDeps = [NSMutableDictionary dictionary];
  for (NSString *depPrototype in main.prototypesOfDirectComponentDependencies) {
    DEExternalComponent *dep = convertedSoFar[depPrototype];
    if (!dep) {
      if (DEComponentAndValues *depMain = localDependencies[depPrototype]) {
        dep =
          [[DEExternalComponent alloc] initWithContainer:depMain
                                      directDependencies:_directDepsFor(depMain, localDependencies, convertedSoFar)];
        convertedSoFar[depPrototype] = dep;
      }
    }
    if (dep) {
      directDeps[depPrototype] = dep;
    }
  }
  return directDeps;
}

- (instancetype)initWithContainer:(DEComponentAndValues *)container
                localDependencies:(NSDictionary<NSString *, DEComponentAndValues *> *)localDependencies
             externalDependencies:(NSDictionary<NSString *, DEExternalComponent *> *)externalDependencies
{
  DEReportMustFixIfNil(container, @"Expected `container` to be non-nil");
  DEReportMustFixIfNil(localDependencies, @"Expected `localDependencies` to be non-nil");
  DEReportMustFixIfNil(externalDependencies, @"Expected `externalDependencies` to be non-nil");
  NSMutableDictionary<NSString *, DEExternalComponent *> *convertedSoFar = [externalDependencies mutableCopy];
  return [self initWithContainer:container
              directDependencies:_directDepsFor(container, localDependencies, convertedSoFar)];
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
  if (![object isKindOfClass:[DEExternalComponent class]]) {
    return NO;
  }

  return [self isEqualToExternalComponentMain:object];
}

- (BOOL)isEqualToExternalComponentMain:(DEExternalComponent *)other
{
  return other && (_container == other->_container || [_container isEqual:other->_container]) &&
    (_directDependencies == other->_directDependencies ||
     [_directDependencies isEqualToDictionary:other->_directDependencies]);
}

- (NSUInteger)hash
{
  NSUInteger hash = DEModelHashCombine(0, _container.hash);
  return DEModelHashCombine(hash, _directDependencies.hash);
}

- (NSString *)description
{
  return [NSString stringWithFormat:@"%@ - \n\t container: %@; \n\t directDependencies: %@; \n",
                                    [super description],
                                    _container,
                                    _directDependencies];
}

- (NSArray<DEResourceInfo *> *)resourcesIncludingDependencies
{
  DIdentifierMutableDictionary<DEResourceInfo *> *allResources =
    [DIdentifierMutableDictionary mutableCopyOf:_container.resources];
  [self
    enumerateAllDirectAndTransitiveDependencies:^DEExternalComponentDependencyTraversalNext(DEExternalComponent *dep) {
      [allResources addEntriesFrom:dep.resources];
      return DEExternalComponentDependencyTraversalKeepTraversing;
    }];
  return allResources.immutableCopy.allValues;
}

- (DIdentifierDictionary<DEValue *> *)staticValuesIncludingDependencies
{
  DIdentifierMutableDictionary<DEValue *> *allValues =
    [DIdentifierMutableDictionary mutableCopyOf:_container.staticValues];
  [self
    enumerateAllDirectAndTransitiveDependencies:^DEExternalComponentDependencyTraversalNext(DEExternalComponent *dep) {
      [allValues addEntriesFrom:dep.staticValues];
      return DEExternalComponentDependencyTraversalKeepTraversing;
    }];
  return allValues.immutableCopy;
}

- (void)enumerateAllDirectAndTransitiveDependencies:
  (DEExternalComponentDependencyTraversalNext (^)(DEExternalComponent *dep))visitor
{
  NSMutableArray<DEExternalComponent *> *queue = [self.directDependencies.allValues mutableCopy];

  while (queue.count > 0) {
    DEExternalComponent *dep = [queue firstObject];
    [queue removeObjectAtIndex:0];

    DEExternalComponentDependencyTraversalNext next = visitor(dep);

    if (next == DEExternalComponentDependencyTraversalStopTraversal) {
      break;
    }
    if (next == DEExternalComponentDependencyTraversalSkipDependencies) {
      continue;
    }

    [queue addObjectsFromArray:dep.directDependencies.allValues];
  }
}

- (NSString *)debugDependencyTree
{
  NSMutableString *result =
    [NSMutableString stringWithFormat:@"%@ %@ (%lx)", self.component.name, self.prototype, (unsigned long)self.hash];
  for (DEExternalComponent *dep in self.directDependencies.objectEnumerator) {
    NSString *inner = dep.debugDependencyTree;
    inner = [inner stringByReplacingOccurrencesOfString:@"\n" withString:@"\n  "];
    [result appendFormat:@"\n  - %@", inner];
  }

  return [result copy];
}

@end

NS_ASSUME_NONNULL_END
