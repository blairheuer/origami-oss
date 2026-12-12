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

#import "DEComponentUpgradeUtils.h"

#import <mutex>

#import <CoreGraphics/CoreGraphics.h>

#import <Model/DEBuiltinInstance+Creation.h>
#import <Model/DECommonPatches.h>
#import <Model/DEComponentUpgradeResult.h>
#import <Model/DEComposition.h>
#import <Model/DECompositionUpgradeResult.h>
#import <Model/DEConnectionModel.h>
#import <Model/DEContainerDiff.h>
#import <Model/DEGlobalVariableSyncer.h>
#import <Model/DELayer.h>
#import <Model/DELayerHierarchy.h>
#import <Model/DEModelUpgradeUtils.h>
#import <Model/DEPatchAndValuesModel.h>
#import <Model/DEPatchEditorData+Mutations.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPatchModel+Classifications.h>
#import <Model/DEPatchModel+Enumerate.h>
#import <Model/DEPatchModel+Mutations.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEPatchModel+UnsafeMutations.h>
#import <Model/DEPatchModel+Utils.h>
#import <Model/DEPatchUpgradeUtils.h>
#import <Model/DEPortBindingModel.h>
#import <Model/DEPortDiff.h>
#import <Model/DEPortModel+Mutations.h>
#import <Model/DEPortModel+Utils.h>
#import <Model/DETypeInfo.h>
#import <Model/DEValue.h>
#import <Model/DEVariableValueItem.h>
#import <Model/DEVirtualPortSyncer.h>
#import <Model/NSNumber+DEIdentifier.h>
#import <Utils/NSArray+DAdditions.h>
#import <Utils/NSDictionary+DAdditions.h>

NS_ASSUME_NONNULL_BEGIN

struct DEComponentUpgradeBindings {
  NSArray<DEPatchInstance *> *updatedPatches = nil;
  NSArray<NSNumber *> *deletedPatches = nil;
  NSArray<DEConnectionModel *> *newConnections = nil;
};

static NSArray<DEPortBindingModel *> *_bindingsOnInstancesForPort(DEPatchContainer *const root,
                                                                  const DEIdentifier mainID,
                                                                  const BOOL isInput,
                                                                  DEPortModel *const port,
                                                                  NSArray<DEPatchInstance *> *const instances)
{
  NSMutableArray<DEPortBindingModel *> *bindings = [NSMutableArray array];
  for (DEPatchInstance *instance in instances) {
    const auto identifierMap = DEIdentifierMapForCopyingMainComponentToInstance(instance.identifier, mainID);
    DEPortModel *bindedPort;
    if (isInput) {
      bindedPort = [instance findInputPort:identifierMap(port.identifier)];
    } else {
      bindedPort = [instance findOutputPort:identifierMap(port.identifier)];
    }
    DEPortBindingModel *bindingModel = [DEPortBindingModel modelWithLayerPort:bindedPort
                                                                   layerPatch:instance
                                                                  onContainer:root];
    if (bindingModel) {
      [bindings addObject:bindingModel];
    }
  }

  return [bindings copy];
}

/**
 Propagates the change of name from a port to a binding patch.
 The name is not exactly copied, since there's some rules that might add some extra context for clarity
 rules are in "DEPortModel -> proposedNameForBinding"

 @param patch the binding patch that needs updating.
 @param port the port to base the new name.
 @param binding the binding object to query info like if the patch is bound entirely.
 @param component the component that is being bound (if any)
 @return the new updated binding patch.
 */
static DEPatchInstance *_updateBindingNameWithNewPort(DEBuiltinInstance *const builtinInstance,
                                                      DEPortModel *const port,
                                                      DEPortBindingModel *const binding,
                                                      const NSUInteger component = 0)
{
  DEBuiltinInstance *bindingPatch = [builtinInstance modelByChangingName:port.name];
  NSString *portName =
    [port proposedNameForBinding:binding.isBoundToEntirePort ? std::nullopt : std::optional<NSUInteger>(component)];
  DEPortModel *portToChange;
  if (binding.isOutputBinding) {
    portToChange = bindingPatch.outputs.firstObject;
  } else {
    portToChange = [bindingPatch valuePortForBindingPatchOrCombiner];
  }
  portToChange = [portToChange modelWithName:portName];
  return [bindingPatch modelByUpdatingPort:portToChange];
}

/**
 This is the main method that handles the update on binding patches
 when changes in the port occur.

 The two changes that can affect the bindings are:
 1) Renaming
 2) Change of type

 For renaming, we have some special rules tied to a particular component and the category of the port.

 Whe the type changes, there could be cases where patches need to be deleted
 For example:
 - If the binding needed a vec port, but now it doesn't we just need to remove the hidden vector port.
 - If the binding is to a component 4, but the type changes from Vec4 to Vec3, we need to remove that binding patch.

 Special notes:
 Inputs can have multiple bindings in the case bindings are for single components
 also and the hiddenVector Port should be included in the sync.
 However only one connection happens to the input port, so the number of bindings is limited by the max number or components.

 Outputs, on the other hand, can have N patches, there's no limit of how many output bindings can be created,
 so we need to sync all of them.

 @param portChanges a diff with the changes on the ports.
 @param root the container of the instances that changed.
 @param mainID the identifier of the main component of all the instances.
 @param isInput to determine correctly if we're working on output or input bindings.
 @param vectorPatchLookup Needed to create new vector patches.
 @param instances the instances that changed
 @return a struct containing the updated patches, and the list of patches that need to be deleted.
 */
static DEComponentUpgradeBindings
_updateBindingPatchesFromPortChanges(NSArray<DEPortDiff *> *const portChanges,
                                     DEPatchContainer *const root,
                                     const DEIdentifier mainID,
                                     const BOOL isInput,
                                     id<DEVectorPatchLookup> _Nullable vectorPatchLookup,
                                     NSArray<DEPatchInstance *> *const instances)
{
  NSMutableArray<DEPatchInstance *> *bindingPatches = [NSMutableArray array];
  NSMutableSet<NSNumber *> *patchesToBeDeleted = [NSMutableSet set];
  NSMutableArray<DEConnectionModel *> *newConnections = [NSMutableArray array];

  for (DEPortDiff *portDiff in portChanges) {
    // First we get all the bindings affected by this port change.
    NSArray<DEPortBindingModel *> *bindings =
      _bindingsOnInstancesForPort(root, mainID, isInput, portDiff.oldPort, instances);

    for (DEPortBindingModel *const binding in bindings) {
      if (portDiff.nameChanged) {
        DEPortModel *const port = portDiff.updatedPort;
        if (binding.isBoundToEntirePort) {
          if (DEBuiltinInstance *bindingPatch = [binding patchRepresentingBindingForEntirePort]) {
            [bindingPatches addObject:_updateBindingNameWithNewPort(bindingPatch, port, binding)];
          }
        } else {
          for (NSUInteger componentIdx = 0; componentIdx < DEMaxComponentCount; ++componentIdx) {
            if (DEBuiltinInstance *bindingPatch = [binding patchRepresentingBindingForPortComponent:componentIdx]) {
              [bindingPatches addObject:_updateBindingNameWithNewPort(bindingPatch, port, binding, componentIdx)];
            }
          }
        }
      }

      if (portDiff.typeChanged) {
        DEPortModel *const port = portDiff.updatedPort;
        DETypeInfo *const typeInfo = port.typeInfo;

        // In case we have a hidden vector port:
        if (!binding.isBoundToEntirePort && !binding.isOutputBinding && binding.hiddenVectorPatch) {
          DEPatchInstance *hiddenVectorPatch = binding.hiddenVectorPatch;

          // If the vector component decreased in the change we need to remove
          // the binding patches that don't fit the new size.
          const NSUInteger oldComponentsCount = DEValueTypeNumberOfComponents(portDiff.oldPort.typeInfo.type);
          const NSUInteger newComponentsCount = DEValueTypeNumberOfComponents(portDiff.updatedPort.typeInfo.type);
          if (newComponentsCount < oldComponentsCount) {
            for (NSUInteger i = newComponentsCount; i < oldComponentsCount; ++i) {
              if (DEPatchInstance *bindingNeedsToBeRemoved = [binding patchRepresentingBindingForPortComponent:i]) {
                [patchesToBeDeleted addObject:@(bindingNeedsToBeRemoved.identifier)];
              }
            }
          }

          // Do we still need a vec patch?
          // If the new component count is just 1, then no, and we are safe to remove it.
          // In that case we need to do the rewiring here from the remaining binding patch to the input port
          if (newComponentsCount > 1) {
            DEPatchInstance *newHiddenVecPatch = [vectorPatchLookup vectorPatchForValueType:typeInfo.type
                                                                                    subtype:typeInfo.subtype];
            newHiddenVecPatch = [newHiddenVecPatch unsafe_modelReusingIdentifiersFromPatch:hiddenVectorPatch];
            newHiddenVecPatch =
              [newHiddenVecPatch modelByApplyingEditorData:[newHiddenVecPatch.editorData withHidden:YES]];
            // new hidden vec patch is patch instance
            [bindingPatches addObject:newHiddenVecPatch];
          } else {
            [patchesToBeDeleted addObject:@(hiddenVectorPatch.identifier)];
            if (DEPatchInstance *bindingPatch = [binding patchRepresentingBindingForEntirePort]) {
              DEConnectionModel *connection =
                [[DEConnectionModel alloc] initWithFromPort:bindingPatch.outputs.firstObject.identifier
                                                  fromPatch:bindingPatch.identifier
                                                     toPort:binding.layerPort.identifier
                                                    toPatch:binding.layerPatch.identifier];
              [newConnections addObject:connection];
            }
          }
        }

        // If we have a binding patch and is not in our list of patches to remove
        // we need to update the type.
        //
        // Create a new patch with the new type and the naming rules of this new port.
        // Then swap all the identifiers and editorData from the old patch to preserve connections and values.
        if (binding.isBoundToEntirePort) {
          if (DEBuiltinInstance *bindingPatch = [binding patchRepresentingBindingForEntirePort];
              bindingPatch && ![patchesToBeDeleted containsObject:@(bindingPatch.identifier)]) {
            DEPatchInstance *newBindingPatch;
            if (binding.isOutputBinding) {
              newBindingPatch = [DEBuiltinInstance layerOutputPatchForPort:port
                                                              onLayerPatch:binding.layerPatch
                                                                  position:CGPointZero];
            } else {
              newBindingPatch = [DEBuiltinInstance bindingPatchModelBasedOffPort:port
                                                                      vectorPort:nil
                                                                    onLayerPatch:binding.layerPatch
                                                                       component:NSNotFound
                                                                        position:CGPointZero];
            }
            newBindingPatch = [newBindingPatch unsafe_modelReusingIdentifiersFromPatch:bindingPatch];
            [bindingPatches addObject:newBindingPatch];
          }
        } else {
          for (NSUInteger componentIdx = 0; componentIdx < DEMaxComponentCount; ++componentIdx) {
            if (DEBuiltinInstance *bindingPatch = [binding patchRepresentingBindingForPortComponent:componentIdx];
                bindingPatch && ![patchesToBeDeleted containsObject:@(bindingPatch.identifier)]) {
              DEPatchInstance *newBindingPatch;
              if (binding.isOutputBinding) {
                newBindingPatch = [DEBuiltinInstance layerOutputPatchForPort:port
                                                                onLayerPatch:binding.layerPatch
                                                                    position:CGPointZero];
              } else {
                const BOOL shouldBeBoundToEntirePort =
                  [patchesToBeDeleted containsObject:@(binding.hiddenVectorPatch.identifier)];
                newBindingPatch =
                  [DEBuiltinInstance bindingPatchModelBasedOffPort:port
                                                        vectorPort:shouldBeBoundToEntirePort
                                                          ? nil
                                                          : binding.hiddenVectorPatch.inputs[componentIdx]
                                                      onLayerPatch:binding.layerPatch
                                                         component:componentIdx
                                                          position:CGPointZero];
              }
              newBindingPatch = [newBindingPatch unsafe_modelReusingIdentifiersFromPatch:bindingPatch];
              [bindingPatches addObject:newBindingPatch];
            }
          }
        }
      }
    };
  }
  return {.updatedPatches = [bindingPatches copy],
          .deletedPatches = [patchesToBeDeleted allObjects],
          .newConnections = [newConnections copy]};
}

DEComponentUpgradeResult *_Nullable upgradeAllInstancesOfComponentIfRequiredIn(
  DEPatchContainer *rootPatch,
  NSString *prototypeOfInstances,
  __kindof DEContainerDiff *_Nullable diff,
  id<DEVectorPatchLookup> _Nullable vectorPatchLookup,
  NSDictionary<NSNumber *, DEValue *> *_Nullable changedContainerPortValues,
  NSDictionary<NSNumber *, DEValue *> *baseUnchangedContainerPortValues,
  DEComponent *updatedMainComponent,
  DIdentifierDictionary<DEValue *> *mainComponentValues,
  NSSet<NSNumber *> *_Nullable portValuesToRemove,
  NSDictionary<NSString *, DPair<DEComponent *, NSNumber *> *> *_Nullable virtualSublayerMains,
  BOOL needsGlobalVariableSync)
{
  if ([rootPatch.prototype isEqualToString:prototypeOfInstances]) {
    // A container can't be upgraded to a different component. Only instances can be upgraded
    return nil;
  }

  // Find all patches with the prototype we need to update (ensure we use the root here)
  NSArray<DEPatchInstance *> *models = [rootPatch findAllInstancesOfPrototypeInGraph:prototypeOfInstances];
  // If we don't have any patches to update, then do nothing.
  if (models.count == 0) {
    return nil;
  }

  return upgradeInstancesOfComponentIn(rootPatch,
                                       models,
                                       diff,
                                       vectorPatchLookup,
                                       changedContainerPortValues,
                                       baseUnchangedContainerPortValues,
                                       updatedMainComponent,
                                       mainComponentValues,
                                       portValuesToRemove,
                                       virtualSublayerMains,
                                       needsGlobalVariableSync);
}

DEComponentUpgradeResult *upgradeInstancesOfComponentIn(
  DEPatchContainer *rootPatch,
  NSArray<DEPatchInstance *> *instancesToUpgrade,
  __kindof DEContainerDiff *_Nullable diff,
  id<DEVectorPatchLookup> _Nullable vectorPatchLookup,
  NSDictionary<NSNumber *, DEValue *> *_Nullable changedContainerPortValues,
  NSDictionary<NSNumber *, DEValue *> *baseUnchangedContainerPortValues,
  DEComponent *updatedMainComponent,
  DIdentifierDictionary<DEValue *> *mainComponentValues,
  NSSet<NSNumber *> *_Nullable portValuesToRemove,
  NSDictionary<NSString *, DPair<DEComponent *, NSNumber *> *> *_Nullable virtualSublayerMains,
  BOOL needsGlobalVariableSync)
{
  const DEIdentifier mainID = updatedMainComponent.identifier;

  // Put all port values into one dictionary
  DIdentifierMutableDictionary<DEValue *> *instanceValues = [DIdentifierMutableDictionary new];
  NSMutableSet<NSNumber *> *instanceValuesToRemove =
    [NSMutableSet setWithCapacity:portValuesToRemove.count * instancesToUpgrade.count];
  NSMutableDictionary<NSNumber *, NSNumber *> *changedPortIdentifiers = [NSMutableDictionary dictionary];

  // Keep track of the updated instances so we can replace them all in our subpatches
  NSMutableDictionary<NSNumber *, DEPatchInstance *> *updatedInstances =
    [NSMutableDictionary dictionaryWithCapacity:instancesToUpgrade.count];

  std::mutex resultsLock;
  const auto &concurrentBlock = [=, &resultsLock](size_t index) {
    DEPatchInstance *oldInstance = instancesToUpgrade[index];
    DEIdentifier instanceId = oldInstance.identifier;

    const auto identifierMap =
      DEIdentifierMapForCopyingMainComponentToInstance(instanceId, updatedMainComponent.identifier);
    DIdentifierDictionary<DEValue *> *remappedValues = remapPortValuesWithPreviousPatchGraph(
      mainComponentValues,
      updatedMainComponent.patchGraph,
      identifierMap,
      instanceId, // Make sure any layers that reference the instance identifier...
      mainID // now reference the main indentifier.
    );

    DEPatchInstance *updatedInstance = [updatedMainComponent newInstanceWithIdentifier:instanceId];
    assert(updatedInstance.identifier == instanceId);

    DEPatchEditorData *editorData = [oldInstance upgradeEditorData:updatedInstance.editorData];
    updatedInstance = [updatedInstance modelByApplyingEditorData:editorData];

    if (oldInstance.name.length != 0) {
      // instance has custom name
      updatedInstance = [updatedInstance modelByChangingName:oldInstance.name];
    }

    // Persist any auto-props from the old instance to the new instance.
    NSArray<DEPortModel *> *autoPropInputPorts = [oldInstance.inputs filter:^BOOL(DEPortModel *port) {
      return port.editorData.virtualSublayerAutoProp;
    }];
    if (autoPropInputPorts.count) {
      updatedInstance =
        [updatedInstance modelWithInputs:[updatedInstance.inputs arrayByAddingObjectsFromArray:autoPropInputPorts]];
    }

    // Figure out which ports changed identifiers so that we can update connections to those ports
    auto changedInputIdentifiers = findChangedPortIdentifiersAfterUpgrade(oldInstance.inputs, updatedInstance.inputs);
    auto changedOutputIdentifiers =
      findChangedPortIdentifiersAfterUpgrade(oldInstance.outputs, updatedInstance.outputs);

    if (changedInputIdentifiers.count ==
        0) { // There is a chance nothing changed. If so, keep pointer equality with the old array
      if ([updatedInstance.inputs isEqual:oldInstance.inputs]) {
        updatedInstance = [updatedInstance modelWithInputs:oldInstance.inputs];
      }
    }
    if (changedOutputIdentifiers.count ==
        0) { // There is a chance nothing changed. If so, keep pointer equality with the old array
      if ([updatedInstance.outputs isEqual:oldInstance.outputs]) {
        updatedInstance = [updatedInstance modelWithOutputs:oldInstance.outputs];
      }
    }

    // If this is a layer, then find the parent and check whether it is a component with a virtual
    // sublayer, and if it is, then we need to resync ourselves to match!
    if (updatedInstance.isLayer) {
      if (DELayer *parentLayer = [rootPatch.layerHierarchy findParentOfLayerWithIdentifier:instanceId]) {
        if (DEPatchInstance *parentInstance = [rootPatch findPatchWithIdentifier:parentLayer.identifier]) {
          if (DPair<DEComponent *, NSNumber *> *pair = virtualSublayerMains[parentInstance.prototype]) {
            // Note: We do not care if the virtual sublayer main was updated, we know that we
            // just updated and need to resync to whatever it is.
            updatedInstance = [DEVirtualPortSyncer syncLayerInstance:updatedInstance
                                             withVirtualSublayerMain:pair.first];
          }
        }
      }
    }

    // Hold the lock to add the results to the shared objects
    std::lock_guard<std::mutex> lock(resultsLock);
    updatedInstances[@(oldInstance.identifier)] = updatedInstance;
    [instanceValues addEntriesFrom:remappedValues];
    for (NSNumber *mainPort in portValuesToRemove) {
      DEIdentifier remapped = identifierMap([mainPort deIdentifierValue]);
      [instanceValuesToRemove addObject:@(remapped)];
    }
    [changedPortIdentifiers addEntriesFromDictionary:changedInputIdentifiers];
    [changedPortIdentifiers addEntriesFromDictionary:changedOutputIdentifiers];

    // Copy any static values from the old input port ID to the new input port ID
    for (DEPortModel *oldPortInput in oldInstance.inputs) {
      NSNumber *oldPortInputID = @(oldPortInput.identifier);
      NSNumber *newInputID = changedInputIdentifiers[oldPortInputID];

      DEValue *inputStaticValue =
        changedContainerPortValues[oldPortInputID] ?: baseUnchangedContainerPortValues[oldPortInputID];
      if (newInputID && inputStaticValue) {
        [instanceValues setObject:inputStaticValue forIdentifier:newInputID.deIdentifierValue];
        [instanceValuesToRemove addObject:oldPortInputID];
      } else {
        // if there is no set value (it's using the default value)
        // and the default value changed, we set the old default
        // as the new value
        DEPortModel *newInput = [updatedInstance findInputPort:newInputID.deIdentifierValue];
        if (newInput && ![oldPortInput.defaultValue isEqualToDEValue:newInput.defaultValue]) {
          [instanceValues setObject:oldPortInput.defaultValue forIdentifier:newInputID.deIdentifierValue];
        }
      }
    }
  };
  dispatch_apply(
    instancesToUpgrade.count, dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), concurrentBlock);

  DEPatchContainer *newRoot = rootPatch;

  if (changedPortIdentifiers.count > 0) {
    NSArray<DEConnectionModel *> *updatedConnections =
      [rootPatch remappedConnections:^DEIdentifier(DEIdentifier ident) {
        if (NSNumber *newPortID = changedPortIdentifiers[@(ident)]) {
          return [newPortID deIdentifierValue];
        } else {
          return ident;
        }
      }];
    newRoot = [newRoot modelWithConnections:updatedConnections];
  }

  // If we have an updated virtual sublayer, that means that the virtual sublayer was updated
  // inside the component for which we are updating instances. This means we need to make sure
  // that any sublayers of those instances have their ports synced to the virtual sublayer.
  if (DPair<DEComponent *, NSNumber *> *pair = virtualSublayerMains[instancesToUpgrade.firstObject.prototype];
      pair.second.boolValue) {
    NSArray<NSNumber *> *componentInstanceIDs =
      [instancesToUpgrade map:^NSNumber *_Nullable(DEPatchInstance *_Nonnull instance) {
        return @(instance.identifier);
      }];
    newRoot = [DEVirtualPortSyncer syncPatchContainer:newRoot
                              forComponentInstanceIDs:componentInstanceIDs
                             usingVirtualSublayerMain:pair.first];
  }

  // If we have a diff that comes from a main component
  // it's possible that ports have been updated
  // These ports (Inputs & Outputs) can have interactions external to the component
  // For example: Bindings
  // Here, we update the bindings associated to a particular port.
  if (diff && [diff isKindOfClass:[DEComponentDiff class]]) {
    DEComponentDiff *mcDiff = diff;

    NSArray<DEPatchInstance *> *instances = updatedInstances.allValues;
    DEComponentUpgradeBindings inputUpgrades =
      _updateBindingPatchesFromPortChanges(mcDiff.changedInputs, newRoot, mainID, YES, vectorPatchLookup, instances);
    DEComponentUpgradeBindings outputUpgrades =
      _updateBindingPatchesFromPortChanges(mcDiff.changedOutputs, newRoot, mainID, NO, vectorPatchLookup, instances);

    NSArray<DEPatchInstance *> *bindingPatches =
      [inputUpgrades.updatedPatches arrayByAddingObjectsFromArray:outputUpgrades.updatedPatches];

    // If there are bindings to be updated, update newRoot.
    if (bindingPatches.count) {
      NSDictionary<NSNumber *, DEPatchInstance *> *updatedBindings =
        [NSDictionary dictionaryWithObjects:bindingPatches
                                    forKeys:[bindingPatches map:^id(DEPatchInstance *obj) {
                                      return @(obj.identifier);
                                    }]];
      newRoot = [newRoot modelWithUpdates:updatedBindings];
    }

    // When changing the type for example from a vec4 to a vec3, if a binding was on the W component, we need to remove that patch.
    NSArray<NSNumber *> *patchesToDelete =
      [inputUpgrades.deletedPatches arrayByAddingObjectsFromArray:outputUpgrades.deletedPatches];
    if (patchesToDelete.count) {
      newRoot = [newRoot modelByDeletingPatchesWithIdentifiers:patchesToDelete];
    }

    for (DEConnectionModel *newConnection in inputUpgrades.newConnections) {
      newRoot = [newRoot modelByAddingConnection:newConnection];
    }
  }

  newRoot = [newRoot
    modelWithUpdates:updatedInstances]; // This also removes any connections that have ports that no longer exist

  // Check if we want to sync global variables
  if (needsGlobalVariableSync) {
    DEPatchContainer *oldRoot = newRoot;
    newRoot = [DEGlobalVariableSyncer syncGlobalVariables:oldRoot];
  }

  return [[DEComponentUpgradeResult alloc] initWithUpgradedRootPatch:newRoot
                                                     portValuesToAdd:instanceValues.immutableCopy
                                                  portValuesToRemove:instanceValuesToRemove];
}

NS_ASSUME_NONNULL_END
