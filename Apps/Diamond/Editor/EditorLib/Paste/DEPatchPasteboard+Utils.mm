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

#import "DEPatchPasteboard+Utils.h"

#import <DEReportObjC/DEReportObjC.h>
#import <EditorLib/DEPastePatchInfo.h>
#import <EditorLib/DEResourceManager.h>
#import <EngineBridge/DEBuiltinLibrary.h>
#import <Model/DEComposition.h>
#import <Model/DECompositionUpgradeResult.h>
#import <Model/DEConnectionModel+Utils.h>
#import <Model/DEFileMetadata+Utils.h>
#import <Model/DELayer+Mutations.h>
#import <Model/DELayerHierarchy.h>
#import <Model/DEModelControllerForcedMigrations.h>
#import <Model/DEModelUpgradeUtils.h>
#import <Model/DEPatchAndValuesModel.h>
#import <Model/DEPatchContainer+Selection.h>
#import <Model/DEPatchContainer+Traversal.h>
#import <Model/DEPatchEditorData+Mutations.h>
#import <Model/DEPatchGraph.h>
#import <Model/DEPatchModel+Classifications.h>
#import <Model/DEPatchModel+Mutations.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEPortEditorData.h>
#import <Model/DEPortModel+Classifications.h>
#import <Model/DEPortValueReader.h>
#import <Model/DEResourceInfo+Utils.h>
#import <Model/DEValue.h>
#import <Model/DEValue+CopyUtils.h>
#import <Model/DEValue+ResourceUtils.h>
#import <Model/NSNumber+DEIdentifier.h>
#import <Utils/NSArray+DAdditions.h>
#import <Utils/NSDictionary+DAdditions.h>
#import <diamond/foundation/defs.h>

@interface DELayerHierarchy (PrivateCopying)

/// Creates a layer hierarchy with the patch identifiers specified in the set.
/// @param identifierSet a set with patch identifiers.
- (instancetype)layerHierarchyByCopyingIdentifiers:(NSSet<NSNumber *> *)identifierSet;
@end

@implementation DELayerHierarchy (PrivateCopying)

- (instancetype)layerHierarchyByCopyingIdentifiers:(NSSet<NSNumber *> *)selectedPatchesSet
{
  NSMutableSet<NSNumber *> *copied = [NSMutableSet set];

  // Create a 'root' hierarchy for copying - we will insert all the children of this root as the pasted hierarchy
  __block DELayer *copiedHierarchy = [DELayer root];

  // We want to expand the set of patches we copy based on layer hierarchy containment (ie if you copy the parent layer, copy its children)
  // To do this we walk the hierarchy, see if any layer is selected that contains children + masks and also include them.
  // Note: This walks in reverse, so we have to build back in reverse as well.
  [self enumerateChildren:^(DELayer *_Nonnull child,
                            DELayer *_Nonnull parent,
                            DELayer *_Nullable maskedBy,
                            NSUInteger level,
                            BOOL *_Nonnull stop) {
    // Are we supposed to copy this hierarchy?
    if ([selectedPatchesSet containsObject:@(child.identifier)]) {
      // only copy non-masked layers OR masked layers who's mask is NOT copied (to avoid double copying masked layers)
      if (maskedBy == nil || ![selectedPatchesSet containsObject:@(maskedBy.identifier)]) {
        // Recursively include all copied identifiers from this hierarchy

        // Add this model to our copied hierarchy (ONLY if NO ancestors are also being copied)
        if (![self areAnyAncestorsOfLayer:child.identifier inIdentifierSet:selectedPatchesSet] &&
            ![copied containsObject:@(child.identifier)]) {
          // Note: We are walking children in reverse, so we must add at the front!
          NSArray<DELayer *> *updatedSublayers = [@[ child ] arrayByAddingObjectsFromArray:copiedHierarchy.sublayers];
          copiedHierarchy = [copiedHierarchy modelWithSublayers:updatedSublayers];
          [copied unionSet:child.identifiersInModel];
        }
      }
    }
  }];

  return [DELayerHierarchy newWithRoot:copiedHierarchy];
}

@end

@interface DEPatchContainer (PrivateCopying)

- (NSArray<DEPatchInstance *> *)instancesForCopyWithIdentifiers:(NSSet<NSNumber *> *)identifierSet;

- (NSArray<DEConnectionModel *> *)connectionsForCopyWithIdentifiers:(NSSet<NSNumber *> *)identifierSet;
@end

@implementation DEPatchContainer (PrivateCopying)

- (NSArray<DEPatchInstance *> *)instancesForCopyWithIdentifiers:(NSSet<NSNumber *> *)identifierSet
{
  NSMutableArray<DEPatchInstance *> *instances = [NSMutableArray array];
  for (DEPatchInstance *patch in self.patchGraph.patches) {
    const auto patchIDNumber = @(patch.identifier);
    if ([identifierSet containsObject:patchIDNumber]) {
      if ([patch isLayerBindingOrCombiner]) {
        // We only want to include selected layer input bindings if the layer is included
        const DEIdentifier layerIdentifier = patch.editorData.layerId;
        if (![identifierSet containsObject:@(layerIdentifier)]) {
          continue;
        }

        [instances addObject:patch];
        // Add hiddenVec if needed.
        if (auto vecPatch = [self hiddenVectorPatchForBinding:static_cast<DEBuiltinInstance *>(patch)]) {
          [instances addObject:vecPatch];
        }
      } else if (patch.isCopyable) {
        [instances addObject:patch];
      }
    }
  }
  return instances;
}

- (NSArray<DEConnectionModel *> *)connectionsForCopyWithIdentifiers:(NSSet<NSNumber *> *)identifierSet
{
  return [self.patchGraph.connections filter:^BOOL(DEConnectionModel *connection) {
    // Exclude all connections going to non-included patches.
    if (![identifierSet containsObject:@(connection.toPatch)]) {
      return NO;
    }

    // Include all connections coming from included patches (which are also going to included patches due to previous check).
    if ([identifierSet containsObject:@(connection.fromPatch)]) {
      return YES;
    }

    // Exclude all connections coming from non-included patches that are hidden (or to non-sibling patches).
    DEPatchInstance *const sourcePatch = [self.patchGraph findPatchWithIdentifier:connection.fromPatch];

    if (!sourcePatch || sourcePatch.editorData.hidden) {
      return NO;
    }

    // Exclude all connections coming from a hidden port on a non-included patches, unless that patch
    // is a wireless broadcaster, in which case we want to keep this connection since it is the wireless
    // connection.
    if (!sourcePatch.isWirelessBroadcaster) {
      DEPortModel *const sourcePort = [sourcePatch findOutputPort:connection.fromPort];
      if (!sourcePort || sourcePort.editorData.hidden) {
        return NO;
      }
    }

    // Exclude all connections to bindings that are missing it's patch binding. They need to be carried together.
    if (sourcePatch.isLayerBindingOrCombiner) {
      return NO;
    }

    // Include connections from non-hidden ports on non-hidden, non-included patches.
    return YES;
  }];
}

@end

struct _InputPortsWithValuesAndResources {
  NSDictionary<DEPatchInstance *, NSSet<DEPortModel *> *> *inputPortsForPatchWithValues = nil;
  NSDictionary<DEPatchInstance *, NSSet<DEPortModel *> *> *inputPortsForPatchWithResources = nil;
};

/// Returns all the input port identifiers and also the ones that are related with resources.
/// @param patchGraph the patch instances and the connections.
static _InputPortsWithValuesAndResources _inputPortsWithValuesAndResources(DEPatchGraph *const patchGraph,
                                                                           const DEIdentifier containerId)
{
  NSMutableDictionary<DEPatchInstance *, NSSet<DEPortModel *> *> *inputPortsForPatchWithValues =
    [NSMutableDictionary dictionary];
  NSMutableDictionary<DEPatchInstance *, NSSet<DEPortModel *> *> *inputPortsForPatchWithResources =
    [NSMutableDictionary dictionary];

  for (DEPatchInstance *instance in patchGraph.patches) {
    NSMutableSet<DEPortModel *> *inputPortsWithValues = [NSMutableSet set];
    NSMutableSet<DEPortModel *> *inputPortsWithResources = [NSMutableSet set];

    for (DEPortModel *port in instance.inputs) {
      DEConnectionModel *connection = [patchGraph findConnectionToInputPort:port.identifier];

      BOOL isConnectionValid = connection != nil // the connection has to exist
        && (connection.fromPatch == containerId // it's a connection from an input (those go from the container id)
            || [patchGraph findPatchWithIdentifier:connection.fromPatch] !=
              nil); // or the patch on the other end of the connection is in the PatchGraph

      // If there's a connection and the initiating patch exist in the graph, this port is dynamic, and we can skip it, since we're only interested in static values.
      if (isConnectionValid) {
        continue;
      }

      [inputPortsWithValues addObject:port];
      if (port.isAbleToReferenceResources) {
        [inputPortsWithResources addObject:port];
      }
    }

    inputPortsForPatchWithValues[instance] = inputPortsWithValues;
    inputPortsForPatchWithResources[instance] = inputPortsWithResources;
  }
  return {
    .inputPortsForPatchWithValues = inputPortsForPatchWithValues,
    .inputPortsForPatchWithResources = inputPortsForPatchWithResources,
  };
}

static DIdentifierDictionary<DEValue *> *
_filteredValuesFromPortIDs(DEPatchGraph *const patchGraph,
                           id<DEPortValueReader> portValueReader,
                           NSDictionary<DEPatchInstance *, NSSet<DEPortModel *> *> *const inputPortsForPatch)
{
  DIdentifierMutableDictionary<DEValue *> *filteredValues = [DIdentifierMutableDictionary new];
  [inputPortsForPatch enumerateKeysAndObjectsUsingBlock:^(
                        DEPatchInstance *_Nonnull instance, NSSet<DEPortModel *> *_Nonnull ports, BOOL *_Nonnull stop) {
    NSMutableDictionary<NSNumber *, DEValue *> *partialPortValues =
      [NSMutableDictionary dictionaryWithCapacity:ports.count];
    for (DEPortModel *port in ports) {
      DEValue *value = [portValueReader readValueForPort:port ofPatch:instance];

      // If this "static" value has a connection, then that means the connection goes outside
      // the copied content. Check to see if we should actually write this value to the port.
      if ([patchGraph findConnectionToInputPort:port.identifier]) {
        value = [value valueToCopyAcrossRemovedConnectionToPort:port inPatchGraph:patchGraph];
      }

      if (value) {
        partialPortValues[@(port.identifier)] = value;
      }
    }
    [filteredValues addEntriesFromNSDictionary:partialPortValues];
  }];

  return [filteredValues immutableCopy];
}

typedef DEResourceInfo *_Nullable (^_DEResourceInfoGetterBlock)(DEIdentifier opaque);

static NSArray<DEResourceInfo *> *
_resourcesFromPortIDs(_DEResourceInfoGetterBlock getResourceInfoBlock,
                      DEPatchGraph *const patchGraph,
                      id<DEPortValueReader> portValueReader,
                      NSDictionary<DEPatchInstance *, NSSet<DEPortModel *> *> *const inputPortsForPatch)
{
  DIdentifierDictionary<DEValue *> *filteredValues =
    _filteredValuesFromPortIDs(patchGraph, portValueReader, inputPortsForPatch);

  NSMutableSet<NSNumber *> *resourceIDs = [NSMutableSet new];
  [filteredValues enumerateObjects:^(DEIdentifier identifier, DEValue *_Nonnull value, BOOL *_Nonnull stop) {
    [resourceIDs addObjectsFromArray:value.possibleResourceIDs.allObjects];
  }];

  return [resourceIDs.allObjects map:^id(NSNumber *object) {
    return getResourceInfoBlock(object.deIdentifierValue);
  }];
}

/// Returns either all document components or external components, that have an instance.
/// @param components the full dictionary of components
/// @param instances the list of instances.
static NSDictionary<NSString *, id> *_filteredComponentsFromInstances(NSDictionary<NSString *, id> *const components,
                                                                      NSArray<DEPatchInstance *> *const instances)
{
  NSMutableDictionary<NSString *, id> *filteredComponents = [NSMutableDictionary dictionary];
  for (DEPatchInstance *instance in instances) {
    if (id component = components[instance.prototype]) {
      filteredComponents[instance.prototype] = component;
    }
  }
  return filteredComponents;
}

static NSDictionary<NSString *, DEComponentAndValues *> *
_addResourcesAndValuesToDocumentComponents(NSDictionary<NSString *, DEComponent *> *const components,
                                           DIdentifierDictionary<DEValue *> *const portValues,
                                           _DEResourceInfoGetterBlock getResourceInfoBlock)
{
  return [components mapObjects:^id(__unused NSString *key, DEComponent *main, __unused BOOL *stop) {
    NSSet<NSNumber *> *resourceValues = nil;
    DIdentifierDictionary<DEValue *> *staticValues =
      findAllStaticValues(main, @ {}, nil, portValues, nil, &resourceValues);

    DIdentifierDictionary<DEResourceInfo *> *resources = [DIdentifierDictionary
      newUsingTemporaryMutableDictionary:^(DIdentifierMutableDictionary *_Nonnull scopedMutableDict) {
        for (NSNumber *resourceValue in resourceValues) {
          DEIdentifier resourceOpaque = resourceValue.deIdentifierValue;
          if (resourceOpaque) {
            scopedMutableDict[resourceOpaque] = getResourceInfoBlock(resourceOpaque);
          }
        }
      }];

    return [[DEComponentAndValues alloc] initWithMain:main staticValues:staticValues resources:resources];
  }];
}

static NSDictionary *
_filteredComponentsFromDocumentComponents(NSDictionary<NSString *, DEComponent *> *const documentComponents,
                                          NSDictionary<NSString *, id> *const allComponents)
{
  NSMutableDictionary<NSString *, id> *filteredComponents = [NSMutableDictionary dictionary];
  for (DEComponent *main in documentComponents.allValues) {
    [filteredComponents
      addEntriesFromDictionary:_filteredComponentsFromInstances(allComponents, main.patchGraph.patches)];
  }
  return filteredComponents;
}

#pragma mark - Patch Pasteboard Category.

@implementation DEPatchPasteboard (Utils)

+ (nullable instancetype)patchPasteboardFromSelection:(NSSet<NSNumber *> *const)identifierSet
                                    componentsFetcher:(id<DEPasteboardComponentsFetcher>)componentsFetcher
                                      resourceManager:(DEResourceManager *const)resourceManager
                                      portValueReader:(id<DEPortValueReader>)portValueReader
                                         staticValues:(DIdentifierDictionary<DEValue *> *const)staticPortValues
{
  DEPatchContainer *container = [componentsFetcher container];
  // For the case where there are not instances being copied just a document component.
  NSDictionary<NSString *, DEComponent *> *copiedDocumentComponent = nil;
  if (identifierSet.count == 1) {
    if (auto dc = [componentsFetcher documentComponentWithID:identifierSet.anyObject.deIdentifierValue]) {
      copiedDocumentComponent = @{dc.prototype : dc};
    }
  }

  __block DEIdentifier virtualSublayerID = DEIdentifierInvalid;
  __block DEIdentifier sublayerContainerID = DEIdentifierInvalid;
  [container.patchGraph.patches
    enumerateObjectsUsingBlock:^(DEPatchInstance *_Nonnull obj, NSUInteger idx, BOOL *_Nonnull stop) {
      if (obj.isVirtualLayer) {
        virtualSublayerID = obj.identifier;
      } else if (obj.isSublayerContainer) {
        sublayerContainerID = obj.identifier;
      }
      *stop = (virtualSublayerID != DEIdentifierInvalid && sublayerContainerID != DEIdentifierInvalid);
    }];

  NSMutableSet *newIdentifierSet = [identifierSet mutableCopy];
  if ([identifierSet containsObject:@(virtualSublayerID)]) {
    // We want to copy the virtual sublayer with its sublayer container always.
    [newIdentifierSet addObject:@(sublayerContainerID)];
  }

  DELayerHierarchy *copiedLayerHierarchy =
    [[container layerHierarchy] layerHierarchyByCopyingIdentifiers:newIdentifierSet];

  copiedLayerHierarchy = [copiedLayerHierarchy layerHierarchyByRemovingLayersPassingTest:^BOOL(DELayer *_Nonnull l) {
    auto p = [container findPatchWithIdentifier:l.identifier];
    if (p) {
      return !p.isCopyable;
    }
    return NO;
  }];

  // The layers to be copied need to be extended based on the copied hierarchy.
  // For instance, if the selection has a group with many layers inside, we should also add those layers to the copy even if those are not explicitly selected.
  [newIdentifierSet unionSet:[copiedLayerHierarchy identifierSet]];

  // This function will also add patches needed for bindings or data patches to work correctly
  // but also could remove patches that are not allowed to be copied like input patches.
  // After this call we would have the final list of patches that need to be copied.
  auto instancesToBeCopied = [container instancesForCopyWithIdentifiers:newIdentifierSet];
  NSSet<NSNumber *> *identifiersToBeCopied = [instancesToBeCopied mapToSet:^id(DEPatchInstance *object) {
    return @(object.identifier);
  }];

  if (instancesToBeCopied.count != identifiersToBeCopied.count) {
    DEReportMustFix(
      @"There is a mismatch on the identifiers to be copied [%ld] vs instances to be copied [%ld], please fix this, this is a pretty bad error",
      identifiersToBeCopied.count,
      instancesToBeCopied.count);
    // If this error happens, this is likely that identifiers < instances because some of the instances are repeated.
    // the engine would crash if we send a duplicated instance, so in order to avoid that, we're removing the duplicates in production, but this should be fixed.
    // the first method to look for errors would be -[DEPatchContainer instancesForCopyWithIdentifiers:]
    auto tmpSet = [NSSet setWithArray:instancesToBeCopied];
    instancesToBeCopied = tmpSet.allObjects;
  }

  DEPatchGraph *patchGraphToBeCopied =
    [DEPatchGraph patchGraphWithPatches:instancesToBeCopied
                            connections:[container connectionsForCopyWithIdentifiers:identifiersToBeCopied]];

  auto portsAndResourcesIdentifiers = _inputPortsWithValuesAndResources(patchGraphToBeCopied, container.identifier);
  auto valuesToBeCopied = _filteredValuesFromPortIDs(
    patchGraphToBeCopied, portValueReader, portsAndResourcesIdentifiers.inputPortsForPatchWithValues);
  auto resourcesToBeCopied = _resourcesFromPortIDs(
    ^DEResourceInfo *_Nullable(DEIdentifier opaque) {
      return [resourceManager resourceInfoForOpaque:opaque];
    },
    patchGraphToBeCopied,
    portValueReader,
    portsAndResourcesIdentifiers.inputPortsForPatchWithResources);

  // Get all the document component dependencies from the instances that need to be copied.
  NSDictionary<NSString *, DEComponent *> *documentComponentsDependencies = copiedDocumentComponent
    ?: _filteredComponentsFromInstances(componentsFetcher.documentComponents, instancesToBeCopied);

  // Now complete the dependencies that might've been created by components that need other components.
  // We run this inside a loop so we keep adding dependencies created by newly added components.
  NSUInteger depCount = 0;
  while (depCount != documentComponentsDependencies.count) {
    depCount = documentComponentsDependencies.count;
    documentComponentsDependencies = [documentComponentsDependencies
      dictionaryByAddingDictionary:_filteredComponentsFromDocumentComponents(documentComponentsDependencies,
                                                                             componentsFetcher.documentComponents)];
  }

  // Virtual sublayers are unique per component, otherwise it puts the prototype in an inconsistent state
  // So if a virtual sublayer is part of the patch graph to be copied we need to generate a new prototype for its local component.
  NSMutableArray<DEPatchInstance *> *updatedInstances =
    [NSMutableArray arrayWithCapacity:patchGraphToBeCopied.patches.count];
  for (DEPatchInstance *instance in patchGraphToBeCopied.patches) {
    DEPatchInstance *newInstance = instance;
    if (instance.isVirtualLayer) {
      auto virtualComponent = documentComponentsDependencies[instance.prototype];
      auto newPrototype = [DEComponent generateVirtualSublayerPrototypeWithIdentifier:DEIdentifierCreate()];
      NSMutableDictionary<NSString *, DEComponent *> *dc = [documentComponentsDependencies mutableCopy];
      [dc removeObjectForKey:instance.prototype];
      dc[newPrototype] = [virtualComponent modelByChangingPrototype:newPrototype];
      documentComponentsDependencies = [dc copy];
      newInstance = [instance modelByChangingPrototype:newPrototype];
    }
    [updatedInstances addObject:newInstance];
  }

  patchGraphToBeCopied = [patchGraphToBeCopied modelWithPatches:updatedInstances];

  // Get all the external component dependencies from the instances that need to be copied, and from all the document components.

  NSDictionary<NSString *, DEExternalComponent *> *externalComponentsToBeCopied =
    _filteredComponentsFromInstances(componentsFetcher.externalComponents, instancesToBeCopied);
  externalComponentsToBeCopied = [externalComponentsToBeCopied
    dictionaryByAddingDictionary:_filteredComponentsFromDocumentComponents(documentComponentsDependencies,
                                                                           componentsFetcher.externalComponents)];

  auto documentComponentsToBeCopied = _addResourcesAndValuesToDocumentComponents(
    documentComponentsDependencies, staticPortValues, ^DEResourceInfo *_Nullable(DEIdentifier opaque) {
      return [resourceManager resourceInfoForOpaque:opaque];
    });

  // Merge all resources in resourcesToBeCopied. {{{
  for (DEComponentAndValues *dc in documentComponentsToBeCopied.allValues) {
    resourcesToBeCopied = [resourcesToBeCopied arrayByAddingObjectsFromArray:dc.resources.allValues];
  }

  for (DEExternalComponent *ec in externalComponentsToBeCopied.allValues) {
    resourcesToBeCopied = [resourcesToBeCopied arrayByAddingObjectsFromArray:ec.resourcesIncludingDependencies];
  }
  // }}}

  // This is needed for fat instances but in a fully normalized world this shouldn't be needed.
  // TODO: Delete this {{{
  for (DEPatchInstance *instance in instancesToBeCopied) {
    id<DEPatchMain> mainComponent =
      externalComponentsToBeCopied[instance.prototype] ?: documentComponentsToBeCopied[instance.prototype];
    valuesToBeCopied =
      [valuesToBeCopied dictionaryByAddingDictionary:[mainComponent staticValuesForInstance:instance.identifier]];
  }
  // }}}

  // We need to copy the resources to a temporary location, because as soon as the original file is closed, we would clean up that folder
  // Otherwise any attempt to paste on a different file after the original file is closed, would result in missing resources.
  NSURL *tempDir = [NSURL fileURLWithPath:NSTemporaryDirectory()];
  resourcesToBeCopied = [resourcesToBeCopied map:^id(DEResourceInfo *object) {
    return [resourceManager copyResource:object toNewLocation:tempDir error:nil];
  }];

  return [[DEPatchPasteboard alloc] initWithGraph:patchGraphToBeCopied
                                        hierarchy:copiedLayerHierarchy
                                           values:valuesToBeCopied
                                        resources:resourcesToBeCopied
                               resourcesCachePath:tempDir
                               externalComponents:externalComponentsToBeCopied
                               documentComponents:documentComponentsToBeCopied];
}

+ (nullable instancetype)patchPasteboardFromPasteInfo:(DEPastePatchInfo *const)pasteInfo
                                  resourceDestination:(NSURL *)resourceDestination
{
  return pasteInfo.patchPasteboard;
}

- (instancetype)prepareForPasteInContainer:(DEPatchContainer *const)container
{
  // We need to give instances new random identifiers but we need to make sure
  // that instances still follow the XOR scheme with their mains
  DEIdentifierMap map = DEIdentifierMapForReshufflingButPreservingComponentXORScheme();

  // Since pastes can contain inbound connections, we need to validate and update those when merging
  // into the current container. First, we need to grab a list of the inbound connections before their
  // identifiers are changed, so we can fix them up or remove them later.
  NSArray<DEConnectionModel *> *inboundConnections = [self.graph inboundConnections];

  // Collect all the layer outputs, as they would need special treatment to keep their references.
  auto layerOutputs = [self.graph.patches filter:^BOOL(DEPatchInstance *_Nonnull obj) {
    return obj.isLayerOutput;
  }];

  DEPatchGraph *remappedGraph = [self.graph copyByApplyingIdentifierMap:map];

  // Now that we have remapped the identifiers, we need to fix all the inbound
  // connections by either (1) removing them if the original source does not exist in the current
  // patch or (2) updating the source on the connection to use the original identifiers of the
  // patch that still exists in the current container.
  if (inboundConnections.count) {
    NSDictionary<NSNumber *, DEConnectionModel *> *newPortToOldInboundConnectionMap =
      [inboundConnections indexBy:^id<NSCopying> _Nullable(DEConnectionModel *_Nonnull connection) {
        return @(map(connection.toPort));
      }];

    NSArray<DEConnectionModel *> *newConnections =
      [remappedGraph.connections map:^id _Nonnull(DEConnectionModel *_Nonnull currentConnection) {
        DEConnectionModel *oldIncomingConnection = newPortToOldInboundConnectionMap[@(currentConnection.toPort)];
        if (oldIncomingConnection) {
          DEPatchInstance *sourcePatch = [container findPatchWithIdentifier:oldIncomingConnection.fromPatch];
          if (sourcePatch) {
            // If we found the source in the current container, then insert a new connection with the old source
            // identifiers and new destination identifiers.
            return [DEConnectionModel modelWithFromPortIdentifier:oldIncomingConnection.fromPort
                                                ofPatchIdentifier:oldIncomingConnection.fromPatch
                                                 toPortIdentifier:currentConnection.toPort
                                                ofPatchIdentifier:currentConnection.toPatch];
          } else {
            return nil;
          }
        } else {
          return currentConnection;
        }
      }];

    remappedGraph = [remappedGraph modelWithConnections:newConnections];
  }

  // Fix layer outputs:
  // Since the remapping of instances also changes the reference layer `editorData.layerId`
  // we need to fix that to keep pointing to the original source if needed.
  if (layerOutputs.count) {
    NSDictionary<NSNumber *, DEPatchInstance *> *layerOutputsMap =
      [layerOutputs indexBy:^id<NSCopying> _Nullable(DEPatchInstance *_Nonnull obj) {
        return @(map(obj.identifier));
      }];

    remappedGraph =
      [remappedGraph modelWithPatches:[remappedGraph.patches map:^id _Nullable(DEPatchInstance *_Nonnull obj) {
                       if (auto instance = layerOutputsMap[@(obj.identifier)]) {
                         DEPatchInstance *sourcePatch = [remappedGraph findPatchWithIdentifier:obj.editorData.layerId];
                         // If the layer reference exists in the remapped graph it means it was part of the copy
                         // so we don't need to do anything.
                         if (!sourcePatch) {
                           const auto layerId = instance.editorData.layerId;
                           DEPatchEditorData *editorData =
                             [[obj.editorData withLayerId:layerId] withDeleteWith:[NSSet setWithObject:@(layerId)]];
                           return [obj modelByApplyingEditorData:editorData];
                         }
                       }
                       return obj;
                     }]];
  }

  // Remove any patches that cannot be pasted. Note that these might have connections
  // to or from them, which will be removed below.
  remappedGraph = [remappedGraph
    modelWithPatches:[remappedGraph.patches filter:^BOOL(DEPatchInstance *subpatch) {
      return (subpatch.editorData.layerId == DEIdentifierInvalid) // Patch is not linked to layer
        ||
        ([container findPatchWithIdentifier:subpatch.editorData.layerId] != nil) // Patch is linked to layer that exists
        || ([remappedGraph findPatchWithIdentifier:subpatch.editorData.layerId] !=
            nil); // Patch is linked to layer also being copied
    }]];

  // Remove any connections that cannot be pasted because the source or destination
  // does or will not exist. Note that patches could be removed above, so this catches
  // any connections to those patches.
  remappedGraph =
    [remappedGraph modelWithConnections:[remappedGraph.connections filter:^BOOL(DEConnectionModel *connection) {
                     // From a patch being pasted or already in container.
                     return (([container findPatchWithIdentifier:connection.fromPatch] != nil) ||
                             ([remappedGraph findPatchWithIdentifier:connection.fromPatch] != nil))
                       // To a patch being pasted or already in container.
                       && (([container findPatchWithIdentifier:connection.toPatch] != nil) ||
                           ([remappedGraph findPatchWithIdentifier:connection.toPatch] != nil));
                   }]];

  auto values = remapPortValuesWithPreviousPatchGraph(
    self.values,
    self.graph,
    map,
    DEIdentifierInvalid, // Any layer values referencing a main will probably break here, but we do not have enough information to stop it.
    DEIdentifierInvalid,
    YES,
    container
      .patchGraph // Provide secondary patch graph of container to find references to layers in container not included in copy.
  );

  return [[DEPatchPasteboard alloc] initWithGraph:remappedGraph
                                        hierarchy:[self.hierarchy copyByApplyingIdentifierMap:map]
                                           values:values
                                        resources:self.resources
                               resourcesCachePath:self.resourcesCachePath
                               externalComponents:self.externalComponents
                               documentComponents:self.documentComponents];
}

- (instancetype)patchPasteboardByAddingResources:(NSArray<DEResourceInfo *> *)resources
                             resourceDestination:(NSURL *)resourceDestination
{
  return [[self.class alloc] initWithGraph:self.graph
                                 hierarchy:self.hierarchy
                                    values:self.values
                                 resources:resources
                        resourcesCachePath:resourceDestination
                        externalComponents:self.externalComponents
                        documentComponents:self.documentComponents];
}

@end
