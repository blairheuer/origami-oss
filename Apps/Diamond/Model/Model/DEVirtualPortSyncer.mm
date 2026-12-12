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

#import "DEVirtualPortSyncer.h"

#import <DEReportObjC/DEReportObjC.h>
#import <Model/DEComposition.h>
#import <Model/DEConnectionModel.h>
#import <Model/DEContainerDiff.h>
#import <Model/DELayerHierarchy.h>
#import <Model/DELayerHierarchyEdit.h>
#import <Model/DEPatchGraph.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPatchModel+Classifications.h>
#import <Model/DEPatchModel+Mutations.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEPortEditorData.h>
#import <Model/DEPortModel.h>
#import <Model/DEPortModel+Mutations.h>
#import <Model/DETypeInfo.h>
#import <Model/DEValue.h>
#import <Model/NSNumber+DEIdentifier.h>
#import <Utils/NSArray+DAdditions.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DEVirtualPortSyncer

+ (NSDictionary<NSString *, DEComponent *> *)_virtualSublayerMapForComposition:(DEComposition *)composition
{
  // Build map of document component prototypes to their virtual sublayer component, if any.
  NSMutableDictionary<NSString *, DEComponent *> *virtualSublayerMap = [NSMutableDictionary new];
  for (DEComponent *const component in composition.documentComponents) {
    NSString *const prototype = component.prototype;
    if (DEComponent *virtualSublayerMain = [composition virtualSublayerMainForComponentPrototype:prototype]) {
      virtualSublayerMap[prototype] = virtualSublayerMain;
    }
  }

  // We also need to grab any virtual sublayers for the external cached components, so that we can
  // update them in the root and document components as well. Note that we do not have to recurse
  // into them here as only the ones in legacyExternalComponents can show up directly.
  for (DEExternalComponent *const externalComponent in composition.externalComponents) {
    NSString *const prototype = externalComponent.prototype;
    if (DEComponent *virtualSublayerMain = [composition virtualSublayerMainForComponentPrototype:prototype]) {
      virtualSublayerMap[prototype] = virtualSublayerMain;
    }
  }

  return [virtualSublayerMap copy];
}

+ (DEComposition *)syncComposition:(DEComposition *const)composition
{
  DEComposition *updatedComposition = composition;

  // Handle the root and document components
  {
    // Build map of document component prototypes to their virtual sublayer component, if any.
    NSDictionary<NSString *, DEComponent *> *virtualSublayerMap =
      [self _virtualSublayerMapForComposition:updatedComposition];

    // NOTE: We still want to update the root and document components even if we found no virtual
    // sublayers, since there could have been virtual sublayers for which we need to clear out info.

    // Update root
    DERoot *updatedRoot = [self _updateContainer:composition.root withVirtualSublayerMap:virtualSublayerMap];
    if (updatedRoot != composition.root) {
      updatedComposition = [updatedComposition compositionWithRoot:updatedRoot];
    }

    // Update each document component to make sure that all layers are synced.
    updatedComposition = [self _updateComposition:updatedComposition
                 documentComponentsWithPrototypes:composition.legacyDocumentComponents.allKeys
                           withVirtualSublayerMap:virtualSublayerMap];
  }

  // Update external components.
  if (composition.externalComponents.count) {
    // These have their own dependencies recursively, so this will update them recursively as well.
    NSMutableDictionary<NSString *, DEExternalComponent *> *updatedExternalComponents =
      [composition.legacyExternalComponents mutableCopy];
    BOOL anyExternalComponentUpdated = NO;
    for (NSString *prototype in updatedExternalComponents.allKeys) {
      DEExternalComponent *externalComponent = updatedExternalComponents[prototype];
      DEExternalComponent *updatedExternalComponent = [self _updateExternalComponent:externalComponent];
      if (updatedExternalComponent != externalComponent) {
        updatedExternalComponents[prototype] = updatedExternalComponent;
        anyExternalComponentUpdated = YES;
      }
    }
    if (anyExternalComponentUpdated) {
      updatedComposition = [updatedComposition compositionWithLegacyExternalComponents:updatedExternalComponents];
    }
  }

  return updatedComposition;
}

+ (DEComposition *)syncComposition:(DEComposition *const)composition
  documentComponentsWithPrototypes:(NSArray<NSString *> *)documentComponentsWithPrototypes
{
  // Build map of document component prototypes to their virtual sublayer component, if any.
  NSDictionary<NSString *, DEComponent *> *virtualSublayerMap = [self _virtualSublayerMapForComposition:composition];

  return [self _updateComposition:composition
    documentComponentsWithPrototypes:documentComponentsWithPrototypes
              withVirtualSublayerMap:virtualSublayerMap];
}

+ (DEComposition *)_updateComposition:(DEComposition *)composition
     documentComponentsWithPrototypes:(NSArray<NSString *> *)documentComponentsWithPrototypes
               withVirtualSublayerMap:(const NSDictionary<NSString *, DEComponent *> *const)virtualSublayerMap
{
  DEComposition *updatedComposition = composition;

  // Update each document component to make sure that all layers are synced.
  NSMutableDictionary<NSString *, DEComponent *> *updatedComponents =
    [composition.legacyDocumentComponents mutableCopy];
  BOOL anyComponentUpdated = NO;
  for (NSString *prototype in documentComponentsWithPrototypes) {
    DEComponent *component = updatedComponents[prototype];
    DEComponent *updatedComponent = [self _updateContainer:component withVirtualSublayerMap:virtualSublayerMap];
    if (updatedComponent != component) {
      updatedComponents[prototype] = updatedComponent;
      anyComponentUpdated = YES;
    }
  }
  if (anyComponentUpdated) {
    updatedComposition = [updatedComposition compositionWithLegacyDocumentComponents:updatedComponents];
  }
  return updatedComposition;
}

+ (__kindof DEPatchContainer *)_updateContainer:(__kindof DEPatchContainer *const)container
                         withVirtualSublayerMap:(const NSDictionary<NSString *, DEComponent *> *const)virtualSublayerMap
{
  // Note that virtual sublayers only affect layers, so we can walk the layer hierarchy
  // to find all components and sublayers that might need updating, starting with root.
  return [self _updateContainer:container
                          layer:container.layerHierarchy.root
          toVirtualSublayerMain:nil
         withVirtualSublayerMap:virtualSublayerMap];
}

+ (__kindof DEPatchContainer *)_updateContainer:(__kindof DEPatchContainer *const)container
                                          layer:(DELayer *const)layer
                          toVirtualSublayerMain:(DEComponent *_Nullable const)toVirtualSublayerMain
                         withVirtualSublayerMap:(const NSDictionary<NSString *, DEComponent *> *const)virtualSublayerMap
{
  __kindof DEPatchContainer *updatedContainer = container;

  // This is the virtual sublayer main for this layer to pass to children. If we do not find
  // one below, then there isn't one, so this defaults to nil.
  DEComponent *nextVirtualSublayerMain = nil;

  // Handle current layer
  if (layer.identifier == DEIdentifierInvalid || layer.identifier == container.identifier) {
    // Ignore the container itself (which is sometimes marked with DEIdentifierInvalid).
  } else if (DEPatchInstance *layerInstance = [container.patchGraph findPatchWithIdentifier:layer.identifier]) {
    // Sync to the passed in virtual sublayer (which can be nil which will clear out any values).
    DEPatchInstance *updatedLayerInstance = [self syncLayerInstance:layerInstance
                                            withVirtualSublayerMain:toVirtualSublayerMain];
    if (layerInstance != updatedLayerInstance) {
      updatedContainer = [updatedContainer modelWithUpdate:updatedLayerInstance];
    }

    // If this layer is a component, grab the virtual sublayer main from it, if there
    // is one, to pass to sublayers below, so they can be synced ot it.
    if (layerInstance.isComponent) {
      nextVirtualSublayerMain = virtualSublayerMap[layerInstance.prototype];
    }
  } else {
    DEReportMustFix(@"Unable to find instance for layer identifier: %llu.", layer.identifier);
  }

  // Recurse on sublayers
  for (DELayer *sublayer in layer.sublayers) {
    updatedContainer = [self _updateContainer:updatedContainer
                                        layer:sublayer
                        toVirtualSublayerMain:nextVirtualSublayerMain
                       withVirtualSublayerMap:virtualSublayerMap];
  }

  // Recurse on masked layers
  for (DELayer *maskedLayer in layer.maskedLayers) {
    updatedContainer = [self _updateContainer:updatedContainer
                                        layer:maskedLayer
                        toVirtualSublayerMain:nil // directly masked layers are not affected by virtual sublayer
                       withVirtualSublayerMap:virtualSublayerMap];
  }

  return updatedContainer;
}

+ (DEExternalComponent *)_updateExternalComponent:(DEExternalComponent *const)externalComponent
{
  DEExternalComponent *updatedExternalComponent = externalComponent;
  NSMutableDictionary<NSString *, DEComponent *> *virtualSublayerMap = [NSMutableDictionary new];

  // Update dependencies and build map to virtual sublayer mains to use to update container.
  {
    NSMutableDictionary<NSString *, DEExternalComponent *> *updatedDirectDependencies =
      [updatedExternalComponent.directDependencies mutableCopy];
    __block BOOL anyChildExternalComponentUpdated = NO;
    [updatedDirectDependencies enumerateKeysAndObjectsUsingBlock:^(NSString *_Nonnull prototype,
                                                                   DEExternalComponent *_Nonnull childExternalComponent,
                                                                   BOOL *_Nonnull stop) {
      // First, recursively update the child external component.
      DEExternalComponent *updatedChildExternalComponent = [self _updateExternalComponent:childExternalComponent];
      if (updatedChildExternalComponent != childExternalComponent) {
        updatedDirectDependencies[prototype] = updatedChildExternalComponent;
        anyChildExternalComponentUpdated = YES;
      }

      // Second, check if it has a virtual sublayer and add it to the map.
      if (DEPatchInstance *virtualSublayerInstance = [childExternalComponent.container.component findVirtualSublayer]) {
        if (DEExternalComponent *virtualSublayerExternalComponent =
              childExternalComponent.directDependencies[virtualSublayerInstance.prototype]) {
          virtualSublayerMap[prototype] = virtualSublayerExternalComponent.container.component;
        } else {
          DECReportMustFix(@"Child cached external component %@ has virtual sublayer but unable to find main.",
                           virtualSublayerInstance.prototype);
        }
      }
    }];
    if (anyChildExternalComponentUpdated) {
      updatedExternalComponent = [[DEExternalComponent alloc] initWithContainer:updatedExternalComponent.container
                                                             directDependencies:updatedDirectDependencies];
    }
  }

  // Update the external component itself with the virtual sublayers of all direct dependencies.
  DEComponent *component = updatedExternalComponent.container.component;
  DEComponent *updatedComponent = [self _updateContainer:component withVirtualSublayerMap:virtualSublayerMap];
  if (updatedComponent != component) {
    DEComponentAndValues *updatedContainer =
      [[DEComponentAndValues alloc] initWithMain:updatedComponent
                                    staticValues:updatedExternalComponent.container.staticValues
                                       resources:updatedExternalComponent.container.resources];
    updatedExternalComponent =
      [[DEExternalComponent alloc] initWithContainer:updatedContainer
                                  directDependencies:updatedExternalComponent.directDependencies];
  }

  return updatedExternalComponent;
}

+ (__kindof DEPatchContainer *)syncPatchContainer:(__kindof DEPatchContainer *const)container
                                    inComposition:(DEComposition *)composition
                               usingContainerDiff:(DEContainerDiff *)containerDiff
{
  __kindof DEPatchContainer *updatedContainer = container;

  // Check for layers that have been moved into or out of parents that have virtual sublayers.
  for (const DELayerHierarchyEdit *const edit in containerDiff.layerHierarchyEditScript) {
    __block DEIdentifier layerID = DEIdentifierInvalid;
    __block DEIdentifier fromParentID = DEIdentifierInvalid;
    __block DEIdentifier toParentID = DEIdentifierInvalid;
    [edit
      matchInsert:^(DELayer *_Nonnull node, DEIdentifier intoParent, NSUInteger atIndex, BOOL intoMaskedLayers) {
        // Insertion to parent
        toParentID = intoParent;
        layerID = node.identifier;
      }
      update:^(DEIdentifier node, DEIdentifier inParent, NSUInteger atIndex, BOOL inMaskedLayers) {
        // n/a
      }
      delete:^(DEIdentifier node, DEIdentifier fromParent, NSUInteger fromIndex, BOOL fromMaskedLayers) {
        // Removed, so nothing to update.
      }
      move:^(DEIdentifier node,
             DEIdentifier fromParent,
             NSUInteger fromIndex,
             BOOL fromMaskedLayers,
             DEIdentifier toParent,
             NSUInteger toIndex,
             BOOL toMaskedLayers) {
        // Move from parent to parent
        fromParentID = fromParent;
        toParentID = toParent;
        layerID = node;
      }];
    // No layer found, so not an edit that matters.
    if (layerID == DEIdentifierInvalid) {
      continue;
    }

    // Unchanged parent, so no change in instance ports.
    if (fromParentID == toParentID) {
      continue;
    }

    // Determine if this came from a parent with a virtual sublayer.
    DEComponent *fromVirtualSublayer = nil;
    if (fromParentID) {
      DEPatchInstance *fromParent = [containerDiff.updatedContainer findPatchWithIdentifier:fromParentID];
      // Check that this parent is a layer component
      if (fromParent.isComponent && fromParent.isLayer) {
        fromVirtualSublayer = [composition virtualSublayerMainForComponentPrototype:fromParent.prototype];
      }
    }

    // Determine if this moved to a parent with a virtual sublayer.
    DEComponent *toVirtualSublayer = nil;
    if (toParentID) {
      DEPatchInstance *toParent = [containerDiff.updatedContainer findPatchWithIdentifier:toParentID];
      // Check that this parent is a layer component
      if (toParent.isComponent && toParent.isLayer) {
        toVirtualSublayer = [composition virtualSublayerMainForComponentPrototype:toParent.prototype];
      }
    }

    // If neither parents have a virtual sublayer, then there is nothing to adjust for this layer.
    if (fromVirtualSublayer == nil && toVirtualSublayer == nil) {
      continue;
    }

    // If both parents have the same virtual sublayer (which would mean they are instances of the
    // same component), then there is nothing to change.
    if (fromVirtualSublayer == toVirtualSublayer) {
      continue;
    }

    // If we get here, then the layer instance needs its ports adjusted based on the current
    // virtual sublayer (or new lack thereof).
    if (DEPatchInstance *layerInstance = [updatedContainer findPatchWithIdentifier:layerID]) {
      DEPatchInstance *updatedLayerInstance = [self syncLayerInstance:layerInstance
                                              withVirtualSublayerMain:toVirtualSublayer];
      if (layerInstance != updatedLayerInstance) {
        updatedContainer = [updatedContainer modelWithUpdate:updatedLayerInstance];
      }
    } else {
      DEReportMustFix(@"Unable to find layer instance %llu to sync virtual ports.", layerID);
    }
  }

  return updatedContainer;
}

+ (__kindof DEPatchContainer *)syncPatchContainer:(__kindof DEPatchContainer *const)container
                          forComponentInstanceIDs:(NSArray<NSNumber *> *)componentInstanceIDs
                         usingVirtualSublayerMain:(DEComponent *)virtualSublayerMain
{
  __kindof DEPatchContainer *updatedContainer = container;

  // Find each component instance
  for (NSNumber *componentInstanceIDNumber in componentInstanceIDs) {
    const DEIdentifier componentInstanceID = componentInstanceIDNumber.deIdentifierValue;
    DELayer *layer = [updatedContainer.layerHierarchy find:componentInstanceID];
    if (!layer) {
      DEReportMustFix(@"Unable to find layer instance %llu for component instance to sync sublayer virtual ports.",
                      componentInstanceID);
      continue;
    }

    // Sync every sublayer of each component instance
    for (DELayer *sublayer in layer.sublayers) {
      if (DEPatchInstance *layerInstance = [updatedContainer findPatchWithIdentifier:sublayer.identifier]) {
        DEPatchInstance *updatedLayerInstance = [self syncLayerInstance:layerInstance
                                                withVirtualSublayerMain:virtualSublayerMain];
        if (layerInstance != updatedLayerInstance) {
          updatedContainer = [updatedContainer modelWithUpdate:updatedLayerInstance];
        }
      } else {
        DEReportMustFix(@"Unable to find layer instance %llu for sublayer to sync virtual ports.", sublayer.identifier);
      }
    }
  }

  return updatedContainer;
}

+ (DEPatchInstance *)syncLayerInstance:(DEPatchInstance *const)layerInstance
               withVirtualSublayerMain:(nullable DEComponent *)virtualSublayerMain
{
  DEPatchInstance *updatedLayerInstance = layerInstance;

  // Generate a map of virtual port tags to their virtual port. This will be empty if there
  // is no virtual sublayer main, which will result in us only clearing ports.
  NSMutableDictionary<NSNumber *, DEPortModel *> *virtualInputTagToPort = [NSMutableDictionary new];
  for (DEPortModel *port in virtualSublayerMain.inputs) {
    virtualInputTagToPort[@(port.tag)] = port;
  }

  // Generate a map of virtual port tags to their virtual port. This will be empty if there
  // is no virtual sublayer main, which will result in us only clearing ports.
  NSMutableDictionary<NSNumber *, DEPortModel *> *virtualOutputTagToPort = [NSMutableDictionary new];
  for (DEPortModel *port in virtualSublayerMain.outputs) {
    virtualOutputTagToPort[@(port.tag)] = port;
  }

  // Update inputs to match the virtual ports (which could be none so we would potentially remove them).
  __block BOOL anyInputUpdated = NO;
  __block NSArray<DEPortModel *> *updatedInputs = [layerInstance.inputs map:^DEPortModel *(DEPortModel *port) {
    const auto portTag = @(port.tag);

    // Find virtual port for this port, if any, and sync to port.
    const DEIdentifier virtualPortID = virtualInputTagToPort[portTag].identifier;
    if (port.virtualPortID != virtualPortID) {
      port = [port modelWithVirtualPortID:virtualPortID];
      anyInputUpdated = YES;
    }

    if (DEPortModel *virtualOutputPort = virtualOutputTagToPort[portTag]) {
      // If this handles an output, remove that output so we know it is handled.
      [virtualOutputTagToPort removeObjectForKey:portTag];
      // If this port is an existing auto-prop, make sure that properties are in sync.
      if (port.editorData.virtualSublayerAutoProp) {
        if (![port.name isEqualToString:virtualOutputPort.name]) {
          port = [port modelWithName:virtualOutputPort.name];
          anyInputUpdated = YES;
        }
        if (![port.typeInfo isEqual:virtualOutputPort.typeInfo]) {
          port = [port modelWithTypeInfo:virtualOutputPort.typeInfo];
          anyInputUpdated = YES;
        }
        if (![port.defaultValue isEqualToDEValue:virtualOutputPort.defaultValue]) {
          port = [port modelWithDefaultValue:virtualOutputPort.defaultValue];
          anyInputUpdated = YES;
        }
      }
    } else if (port.editorData.virtualSublayerAutoProp) {
      // If it does not handle an output, but is an auto-prop, remove it!
      anyInputUpdated = YES;
      return nil;
    }

    return port;
  }];

  // Add auto-props for any virtual output ports not already found.
  [virtualOutputTagToPort enumerateKeysAndObjectsUsingBlock:^(
                            NSNumber *_Nonnull tag, DEPortModel *_Nonnull autoOutputPort, BOOL *_Nonnull stop) {
    // Grab editor data and mark as a virtual sublayer auto-prop.
    DEPortEditorData *editorData = [autoOutputPort.editorData withVirtualSublayerAutoProp:YES];

    // If no category specified, default to our category so it will show up in group at bottom.
    if (editorData.category.length == 0) {
      editorData = [editorData withCategory:@"Auto Properties"];
    }

    DEPortModel *autoInputPort = [[DEPortModel alloc] initWithName:autoOutputPort.name
                                                        identifier:DEIdentifierCreate()
                                                               tag:autoOutputPort.tag
                                                          typeInfo:autoOutputPort.typeInfo
                                                      defaultValue:autoOutputPort.defaultValue
                                                        editorData:editorData
                                                      loopBehavior:autoOutputPort.loopBehavior
                                                     virtualPortID:DEIdentifierInvalid];
    updatedInputs = [updatedInputs arrayByAddingObject:autoInputPort];
    anyInputUpdated = YES;
  }];

  if (anyInputUpdated) {
    updatedLayerInstance = [updatedLayerInstance modelWithInputs:updatedInputs];
  }

  return updatedLayerInstance;
}

@end

NS_ASSUME_NONNULL_END
