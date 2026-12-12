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

#import "DEPatchContainer+Upgrade.h"

#import <DEReportObjC/DEReportObjC.h>
#import <Model/DEComponentUpgradeResult.h>
#import <Model/DEConnectionModel+Utils.h>
#import <Model/DEDictionaryBasedStaticPortValueReader.h>
#import <Model/DEModelUpgradeUtils.h>
#import <Model/DEPatchGraph.h>
#import <Model/DEPatchModel+Mutations.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEPatchUpgradeUtils.h>
#import <Model/DEPortModel.h>
#import <Model/DEValue.h>
#import <Utils/DESafeAccess.h>
#import <Utils/NSArray+DAdditions.h>

@implementation DEPatchContainer (Upgrade)

- (DEComponentUpgradeResult *)upgradeComponentInstance:(DEComponentInstance *)instance
                                              fromMain:(id<DEPatchMain>)oldComponent
                                                toMain:(id<DEPatchMain>)newComponent
                       portMappingFromOldMainToNewMain:(DEIdentifierMap)portMappingFromOldMainToNewMain
                                       portValueReader:(id<DEStaticPortValueReader>)portValueReader
{
  DEReportMustFixIf(oldComponent.type != newComponent.type,
                    @"You should not replace a patch with a patch of another type (graph/layer).");

  DEPatchInstance *newInstance = [newComponent newInstanceWithIdentifier:instance.identifier];
  newInstance = [newInstance modelByApplyingEditorData:[instance upgradeEditorData:newInstance.editorData]];

  DEIdentifierMap fromOldMainToOldInstance =
    DEIdentifierMapForCopyingMainComponentToInstance(instance.identifier, oldComponent.identifier);
  DEIdentifierMap fromOldMainToNewInstance = DEComposeIdentifierMaps(
    portMappingFromOldMainToNewMain,
    DEIdentifierMapForCopyingMainComponentToInstance(newInstance.identifier, newComponent.identifier),
    nil);

  DIdentifierMutableDictionary<DEValue *> *instanceValuesWithOldMainIds = [DIdentifierMutableDictionary new];
  NSMutableSet<NSNumber *> *portValuesToRemove = [NSMutableSet set];
  NSMutableArray<DEConnectionModel *> *connectionsToAdd = [NSMutableArray array];
  NSMutableArray<DEConnectionModel *> *connectionsToRemove = [NSMutableArray array];

  // We go over the inputs and collect the static values and the updated incoming connections
  for (DEPortModel *oldMainInputPort in oldComponent.inputs) {
    DEIdentifier oldInstanceInputId = fromOldMainToOldInstance(oldMainInputPort.identifier);
    DEIdentifier newInstanceInputId = fromOldMainToNewInstance(oldMainInputPort.identifier);

    DEValue *_Nullable staticValue = [portValueReader readStaticValueForMainInputPort:oldMainInputPort
                                                                  ofComponentInstance:instance
                                                                              inScope:self];
    if (staticValue) {
      instanceValuesWithOldMainIds[oldMainInputPort.identifier] = staticValue;
      if (oldInstanceInputId != newInstanceInputId) {
        [portValuesToRemove addObject:@(oldInstanceInputId)];
      }
    }

    DEConnectionModel *_Nullable connectionToInput = [self findConnectionToInputPort:oldInstanceInputId];
    if (connectionToInput) {
      [connectionsToRemove addObject:connectionToInput];
      [connectionsToAdd addObject:[DEConnectionModel modelWithFromPortIdentifier:connectionToInput.fromPort
                                                               ofPatchIdentifier:connectionToInput.fromPatch
                                                                toPortIdentifier:newInstanceInputId
                                                               ofPatchIdentifier:newInstance.identifier]];
    }

    // If this is a static input with no value or connection (uses the default)
    // and the default changed, set the old default.
    if (!staticValue && !connectionToInput) {
      DEIdentifier newMainInputId = portMappingFromOldMainToNewMain(oldMainInputPort.identifier);
      DEPortModel *newMainInputPort =
        [[newComponent inputs] de_firstObjectPassingTest:^BOOL(DEPortModel *input, NSUInteger idx, BOOL *stop) {
          return input.identifier == newMainInputId;
        }];

      if (newMainInputPort && ![oldMainInputPort.defaultValue isEqualToDEValue:newMainInputPort.defaultValue]) {
        instanceValuesWithOldMainIds[oldMainInputPort.identifier] = oldMainInputPort.defaultValue;
      }
    }
  }

  // We go over the outputs and collect the updated outgoing connections
  for (DEPortModel *oldMainOutputPort in oldComponent.outputs) {
    DEIdentifier oldInstanceOutputId = fromOldMainToOldInstance(oldMainOutputPort.identifier);
    DEIdentifier newInstanceOutputId = fromOldMainToNewInstance(oldMainOutputPort.identifier);

    NSArray<DEConnectionModel *> *connectionsFromOutput = [self findConnectionsFromOutputPort:oldInstanceOutputId];
    for (DEConnectionModel *connectionFromOutput in connectionsFromOutput) {
      [connectionsToRemove addObject:connectionFromOutput];
      [connectionsToAdd addObject:[DEConnectionModel modelWithFromPortIdentifier:newInstanceOutputId
                                                               ofPatchIdentifier:newInstance.identifier
                                                                toPortIdentifier:connectionFromOutput.toPort
                                                               ofPatchIdentifier:connectionFromOutput.toPatch]];
    }
  }

  NSArray<DEPatchInstance *> *updatedPatches = [self.patchGraph.patches map:^id(DEPatchInstance *object) {
    if (object.identifier == newInstance.identifier) {
      return newInstance;
    }
    return object;
  }];

  NSArray<DEConnectionModel *> *remainingConnections =
    [self.patchGraph.connections filter:^BOOL(DEConnectionModel *connection) {
      return ![connectionsToRemove containsObject:connection];
    }];
  NSArray<DEConnectionModel *> *updatedConnections =
    [remainingConnections arrayByAddingObjectsFromArray:connectionsToAdd];

  DEPatchGraph *updatedPatchGraph =
    [[self.patchGraph modelWithPatches:updatedPatches] modelWithConnections:updatedConnections];

  DEPatchContainer *updatedContainer = [self modelWithPatchGraph:updatedPatchGraph];

  DIdentifierDictionary<DEValue *> *newInstanceValues = [newComponent staticValuesForInstance:instance.identifier];
  const auto additionalValues = remapPortValuesWithPreviousPatchGraph(
    instanceValuesWithOldMainIds.immutableCopy,
    self.patchGraph,
    fromOldMainToNewInstance,
    oldComponent.identifier, // Remap any layer values referencing the old component main...
    newComponent.identifier, // to the new component main.
    NO // These values are external to the component, so we should not try to remap a potential layer being passed as an input port.
  );
  newInstanceValues = [newInstanceValues dictionaryByAddingDictionary:additionalValues];

  return [[DEComponentUpgradeResult alloc] initWithUpgradedRootPatch:updatedContainer
                                                     portValuesToAdd:newInstanceValues
                                                  portValuesToRemove:portValuesToRemove];
}

- (DEComponentUpgradeResult *)upgradeComponentInstances:(NSArray<DEPatchInstance *> *)instances
                                               fromMain:(id<DEPatchMain>)oldComponent
                                                 toMain:(id<DEPatchMain>)newComponent
                        portMappingFromOldMainToNewMain:(DEIdentifierMap)portMappingFromOldMainToNewMain
                                        portValueReader:(id<DEStaticPortValueReader>)portValueReader
{
  DEPatchContainer *resultingContainer = self;
  DIdentifierMutableDictionary<DEValue *> *portValuesToAdd = [DIdentifierMutableDictionary new];
  NSMutableSet<NSNumber *> *portValuesToRemove = [NSMutableSet set];

  for (DEPatchInstance *instance in instances) {
    if (DEComponentInstance *componentInstance = DESafeCastToClass(instance, DEComponentInstance)) {
      DEComponentUpgradeResult *result = [resultingContainer upgradeComponentInstance:componentInstance
                                                                             fromMain:oldComponent
                                                                               toMain:newComponent
                                                      portMappingFromOldMainToNewMain:portMappingFromOldMainToNewMain
                                                                      portValueReader:portValueReader];

      resultingContainer = result.upgradedRootPatch;
      [portValuesToAdd addEntriesFrom:result.portValuesToAdd];
      [portValuesToRemove unionSet:result.portValuesToRemove];
    }
  }

  return [[DEComponentUpgradeResult alloc] initWithUpgradedRootPatch:resultingContainer
                                                     portValuesToAdd:portValuesToAdd.immutableCopy
                                                  portValuesToRemove:portValuesToRemove];
}

- (DEComponentUpgradeResult *)upgradeAllComponentInstancesOfMain:(id<DEPatchMain>)oldComponent
                                                          toMain:(id<DEPatchMain>)newComponent
                                 portMappingFromOldMainToNewMain:(DEIdentifierMap)portMappingFromOldMainToNewMain
                                                 portValueReader:(id<DEStaticPortValueReader>)portValueReader
{
  NSArray<DEPatchInstance *> *instances = [self findAllInstancesOfMain:oldComponent];

  return [self upgradeComponentInstances:instances
                                fromMain:oldComponent
                                  toMain:newComponent
         portMappingFromOldMainToNewMain:portMappingFromOldMainToNewMain
                         portValueReader:portValueReader];
}

@end

@implementation DEComponentAndValues (Upgrade)

- (instancetype)upgradeAllComponentInstancesOfMain:(id<DEPatchMain>)oldComponent
                                            toMain:(id<DEPatchMain>)newComponent
                   portMappingFromOldMainToNewMain:(DEIdentifierMap)portMappingFromOldMainToNewMain
                                        mainLookup:(id<DEMainLookup>)mainLookup
{
  id<DEStaticPortValueReader> portValueReader =
    [[DEDictionaryBasedStaticPortValueReader alloc] initWithStaticValues:self.staticValues mainLookup:mainLookup];

  DEComponent *main = self.component;
  DEComponentUpgradeResult *result = [main upgradeAllComponentInstancesOfMain:oldComponent
                                                                       toMain:newComponent
                                              portMappingFromOldMainToNewMain:portMappingFromOldMainToNewMain
                                                              portValueReader:portValueReader];

  DIdentifierMutableDictionary<DEValue *> *mutableStaticValues =
    [DIdentifierMutableDictionary mutableCopyOf:self.staticValues];
  [mutableStaticValues addEntriesFrom:result.portValuesToAdd];
  [mutableStaticValues removeEntriesForIdentifiers:result.portValuesToRemove];

  DEComponent *updatedMain = result.upgradedRootPatch;
  return [[[self class] alloc] initWithMain:updatedMain
                               staticValues:mutableStaticValues.immutableCopy
                                  resources:self.resources];
}

@end
