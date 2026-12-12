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

#import "DEComposition+GlobalVariables.h"

#import <Model/DEGlobalBroadcasterToReceiversState.h>
#import <Model/DEGlobalVariableConnection.h>
#import <Model/DEPatchEditorData.h>
#import <Model/DEPatchGraph.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPatchModel+Classifications.h>
#import <Model/DEPortEditorData.h>
#import <Model/DEPortModel.h>
#import <Model/DEWirelessReceiver.h>

@implementation DEComposition (GlobalVariables)

// Finds the children of the current container and add the current container as a parent to all its children
- (void)findChildrenOfCurrentContainer:(DEPatchContainer *)container
                parentsOfEachContainer:
                  (NSMutableDictionary<NSString *, NSMutableArray<NSString *> *> *)parentsOfEachContainer
{
  NSString *containerPrototype = container.isRoot ? @"root" : container.prototype;

  for (NSString *prototype in container.prototypesOfDirectComponentDependencies) {
    DEComponent *component = [self documentComponentWithPrototype:prototype];
    if (component == nil) {
      continue; // not a local component
    }
    // check if the patch has not yet been added to the map
    if (!parentsOfEachContainer[prototype]) {
      // add the current container as a parent to its child component
      parentsOfEachContainer[prototype] = @[ containerPrototype ].mutableCopy;
    } else {
      if ([parentsOfEachContainer[prototype] containsObject:containerPrototype]) {
        continue;
      }
      // add the current container as another parent to its child component
      [parentsOfEachContainer[prototype] addObject:containerPrototype];
    }
  }
}

// Populates a dictionary mapping components to their parents
- (NSDictionary<NSString *, NSMutableArray<NSString *> *> *)findParentsOfEachContainer
{
  NSMutableDictionary<NSString *, NSMutableArray<NSString *> *> *parentsOfEachContainer = [NSMutableDictionary new];
  // Find all components that have the root as a parent
  [self findChildrenOfCurrentContainer:self.root parentsOfEachContainer:parentsOfEachContainer];
  // Find all parents of each component in the composition
  for (DEComponent *subcomponent in self.documentComponents) {
    [self findChildrenOfCurrentContainer:subcomponent parentsOfEachContainer:parentsOfEachContainer];
  }

  return [parentsOfEachContainer copy];
}

// Finds the global wireless broadcasters in the given container
- (NSArray<DEWirelessReceiverOrigin *> *)findGlobalWirelessBroadcastersInContainer:(DEPatchContainer *)container
{
  NSString *containerPrototype = container.isRoot ? @"root" : container.prototype;
  NSMutableArray<DEWirelessReceiverOrigin *> *globalBroadcastersInCurrentContainer = [NSMutableArray new];
  for (DEPatchInstance *patch in container.patchGraph.patches) {
    if ([patch isGlobalWirelessBroadcaster]) {
      DETypeInfo *broadcasterType = patch.inputs[0].typeInfo;
      [globalBroadcastersInCurrentContainer
        addObject:[DEWirelessReceiverOrigin globalBroadcasterWithBroadcasterPatchName:patch.name
                                                             broadcasterPatchTypeInfo:broadcasterType
                                                                            container:containerPrototype]];
    }
  }

  return [globalBroadcastersInCurrentContainer copy];
}

// Helper recursive function to find available global wireless broadcasters
- (NSArray<DEWirelessReceiverOrigin *> *)
  helperFindAvailableGlobalWirelessBroadcastersForContainer:(DEPatchContainer *)container
                                                    parents:(NSDictionary<NSString *, NSMutableArray<NSString *> *> *)
                                                              parentDictionary
                                 visitedComponentPrototypes:(NSMutableSet<NSString *> *)visitedComponentPrototypes
                                 pendingComponentPrototypes:(NSMutableArray<NSString *> *)pendingComponentPrototypes
                                         globalBroadcasters:(NSMutableArray<DEWirelessReceiverOrigin *> *)
                                                              globalBroadcastersAvailableToCurrentContainer
{
  NSString *prototypeForContainer = container.isRoot ? @"root" : container.prototype;
  [pendingComponentPrototypes addObject:prototypeForContainer];

  while (pendingComponentPrototypes.count > 0) {
    // Grab the next container to process
    NSString *containerPrototype = pendingComponentPrototypes.firstObject;
    [pendingComponentPrototypes removeObjectAtIndex:0];

    // Make sure we only visit once
    if ([visitedComponentPrototypes containsObject:containerPrototype]) {
      continue; // already processed
    }
    [visitedComponentPrototypes addObject:containerPrototype];

    // Add parents of current container to pending container prototypes.
    NSArray<NSString *> *parents = parentDictionary[containerPrototype];
    if (parents.count > 0) {
      [pendingComponentPrototypes addObjectsFromArray:parents];
    }

    // Grab broadcasters from the container
    NSArray<DEWirelessReceiverOrigin *> *broadcastersFromContainer;

    if ([containerPrototype isEqualToString:@"root"]) {
      broadcastersFromContainer = [self findGlobalWirelessBroadcastersInContainer:self.root];
    } else {
      broadcastersFromContainer =
        [self findGlobalWirelessBroadcastersInContainer:[self documentComponentWithPrototype:containerPrototype]];
    }
    [globalBroadcastersAvailableToCurrentContainer addObjectsFromArray:broadcastersFromContainer];
  }
  return [globalBroadcastersAvailableToCurrentContainer copy];
}

// Finds all global wireless broadcasters that would be available to any wireless receiver in the given container. This includes any global wireless broadcasters in the given container and in the ancestors of the given container.
- (NSArray<DEWirelessReceiverOrigin *> *)
  findAvailableGlobalWirelessBroadcastersForContainer:(DEPatchContainer *)container
                                              parents:(NSDictionary<NSString *, NSMutableArray<NSString *> *> *)
                                                        parentDictionary
{
  NSMutableArray<DEWirelessReceiverOrigin *> *globalBroadcastersAvailableToCurrentContainer = [NSMutableArray new];

  // Setup to start processing current container
  NSMutableSet<NSString *> *visitedComponentPrototypes = [NSMutableSet new];
  NSMutableArray<NSString *> *pendingComponentPrototypes = [NSMutableArray new];

  return [[self helperFindAvailableGlobalWirelessBroadcastersForContainer:container
                                                                  parents:parentDictionary
                                               visitedComponentPrototypes:visitedComponentPrototypes
                                               pendingComponentPrototypes:pendingComponentPrototypes
                                                       globalBroadcasters:globalBroadcastersAvailableToCurrentContainer]
    copy];
}

// This method returns whether or not a component is currently in the document.  Note that this is used specifically when finding the associated wireless receivers and proxy ports to a given global broadcaster.  Note that we only want to include those that have valid connections in the document, not any receivers or proxy ports that have the same name and type but are located in a component that is only visible in the patch picker library.
- (BOOL)componentIsInDocument:(DEPatchContainer *)container
                      parents:(NSDictionary<NSString *, NSMutableArray<NSString *> *> *)parents
{
  // If the container is the root or has the root as one of its parents, return true
  if (container.isRoot ||
      ([parents objectForKey:container.prototype] && [parents[container.prototype] containsObject:@"root"])) {
    return YES;
  }
  // If the container does not have any parents, it is not in the document.  If the container does have parents but its list of parents does not contain the root, then it is also not in the document. Check each parent recursively to travel up towards the root.
  for (NSString *parent in parents[container.prototype]) {
    if ([self componentIsInDocument:[self documentComponentWithPrototype:parent] parents:parents]) {
      // If one of the parents returns YES, return YES
      return YES;
    }
  }
  return NO;
}

// This method maps a global broadcaster to its associated global proxy ports on the given container. Note that this is used when finding all of a global broadcaster's associated global proxy ports, which will be stored on DECascadingGlobalVariableState.
- (NSMutableDictionary<DEWirelessReceiverOrigin *, NSMutableArray<DEWirelessReceiver *> *> *)
  findGlobalProxyPortsInContainer:(DEPatchContainer *)container
          broadcasterToProxyPorts:
            (NSMutableDictionary<DEWirelessReceiverOrigin *, NSMutableArray<DEWirelessReceiver *> *> *)
              broadcasterToProxyPorts
                foundBroadcasters:
                  (NSMutableDictionary<DEGlobalVariableConnection *, DEWirelessReceiverOrigin *> *)foundBroadcasters
                          parents:(NSDictionary<NSString *, NSMutableArray<NSString *> *> *)parents
{
  NSString *prototypeForContainer = container.isRoot ? @"root" : container.prototype;

  // Get all the global broadcasters for this container
  NSArray<DEWirelessReceiverOrigin *> *globalBroadcasters = [self findGlobalWirelessBroadcastersInContainer:container];

  // Go through the subpatches in this container
  for (DEPatchInstance *subcomponent in container.patchGraph.patches) {
    if ([subcomponent isComponent] && [self componentIsInDocument:container parents:parents]) {
      // See if the component has global variable proxy ports
      for (DEPortModel *input in subcomponent.inputs) {
        if (input.editorData.globalVariableProxy) {
          DEGlobalVariableConnection *broadcaster =
            [[DEGlobalVariableConnection alloc] initWithPatchName:input.name patchTypeInfo:input.typeInfo];
          DEWirelessReceiver *port = [[DEWirelessReceiver alloc] initWithReceiverName:input.name
                                                                     receiverTypeInfo:input.typeInfo
                                                                      receiverPatchID:subcomponent.identifier
                                                                       receiverPortID:input.identifier
                                                                            container:prototypeForContainer];
          DEWirelessReceiverOrigin *broadcasterAsOrigin =
            [DEWirelessReceiverOrigin globalBroadcasterWithBroadcasterPatchName:input.name
                                                       broadcasterPatchTypeInfo:input.typeInfo
                                                                      container:prototypeForContainer];

          // See if the associated broadcaster is in the same container
          if ([globalBroadcasters containsObject:broadcasterAsOrigin]) {
            // If there is a matching global broadcaster in the current container, create a new DEWirelessReceiverOrigin object.  Any associated global proxy ports found below this point are connected to the global broadcaster in this container, not the global broadcaster with the same name and type in a parent container.
            if (![broadcasterToProxyPorts objectForKey:broadcasterAsOrigin]) {
              NSMutableArray<DEWirelessReceiver *> *ports = [NSMutableArray arrayWithObject:port];
              broadcasterToProxyPorts[broadcasterAsOrigin] = ports;
            } else {
              [broadcasterToProxyPorts[broadcasterAsOrigin] addObject:port];
            }
            // Update the most recent found broadcaster with this name and type
            foundBroadcasters[broadcaster] = broadcasterAsOrigin;
          } else if (DEWirelessReceiverOrigin *oldBroadcasterOrigin = [foundBroadcasters objectForKey:broadcaster]) {
            // The associated broadcaster is in a parent container, so add the receiver to the map
            if (![broadcasterToProxyPorts objectForKey:oldBroadcasterOrigin]) {
              NSMutableArray<DEWirelessReceiver *> *ports = [NSMutableArray arrayWithObject:port];
              broadcasterToProxyPorts[oldBroadcasterOrigin] = ports;
            } else {
              [broadcasterToProxyPorts[oldBroadcasterOrigin] addObject:port];
            }
          }
          // Otherwise, the associated broadcaster is not in a parent container or this container, so do nothing.
        }
      }
    }
  }

  return broadcasterToProxyPorts;
}

// This method maps a global broadcaster to its associated global wireless receivers in the given container. Note that this is used when finding all of a global broadcaster's associated global wireless receivers, which will be stored on DECascadingGlobalVariableState.
- (NSMutableDictionary<DEWirelessReceiverOrigin *, NSMutableArray<DEWirelessReceiver *> *> *)
  findAllReceiversInContainer:(DEPatchContainer *)container
       broadcasterToReceivers:
         (NSMutableDictionary<DEWirelessReceiverOrigin *, NSMutableArray<DEWirelessReceiver *> *> *)
           broadcasterToReceivers
            foundBroadcasters:
              (NSMutableDictionary<DEGlobalVariableConnection *, DEWirelessReceiverOrigin *> *)foundBroadcasters
                      parents:(NSDictionary<NSString *, NSMutableArray<NSString *> *> *)parents
{
  NSString *prototypeForContainer = container.isRoot ? @"root" : container.prototype;

  // Get all the global broadcasters for this container
  NSArray<DEWirelessReceiverOrigin *> *globalBroadcasters = [self findGlobalWirelessBroadcastersInContainer:container];

  // Go through the subpatches in this container
  for (DEPatchInstance *subcomponent in container.patchGraph.patches) {
    // Check that the subcomponent is a global wireless receiver that is currently present in the document.  We do not want to include global wireless receivers that are in document components that only exist in the patch picker library and have been deleted from the patch graph.
    if ([subcomponent isGlobalWirelessReceiver] && [self componentIsInDocument:container parents:parents]) {
      DEWirelessReceiver *receiver = [[DEWirelessReceiver alloc] initWithReceiverName:subcomponent.name
                                                                     receiverTypeInfo:subcomponent.inputs[0].typeInfo
                                                                      receiverPatchID:subcomponent.identifier
                                                                       receiverPortID:subcomponent.inputs[0].identifier
                                                                            container:prototypeForContainer];
      DEGlobalVariableConnection *broadcaster =
        [[DEGlobalVariableConnection alloc] initWithPatchName:subcomponent.name
                                                patchTypeInfo:subcomponent.outputs[0].typeInfo];
      DEWirelessReceiverOrigin *broadcasterAsOrigin =
        [DEWirelessReceiverOrigin globalBroadcasterWithBroadcasterPatchName:subcomponent.name
                                                   broadcasterPatchTypeInfo:subcomponent.inputs[0].typeInfo
                                                                  container:prototypeForContainer];
      // See if the associated broadcaster is in the same container
      if ([globalBroadcasters containsObject:broadcasterAsOrigin]) {
        // If there is a matching global broadcaster in the current container, create a new DEWirelessReceiverOrigin object.  Any associated global wireless receivers found below this point are connected to the global broadcaster in this container, not the global broadcaster with the same name and type in a parent container.
        if (![broadcasterToReceivers objectForKey:broadcasterAsOrigin]) {
          NSMutableArray<DEWirelessReceiver *> *receivers = [NSMutableArray arrayWithObject:receiver];
          broadcasterToReceivers[broadcasterAsOrigin] = receivers;
        } else {
          [broadcasterToReceivers[broadcasterAsOrigin] addObject:receiver];
        }
        // Update the most recent found broadcaster with this name and type
        foundBroadcasters[broadcaster] = broadcasterAsOrigin;
      } else if (DEWirelessReceiverOrigin *oldBroadcasterOrigin = [foundBroadcasters objectForKey:broadcaster]) {
        // The associated broadcaster is in a parent container, so add the receiver to the map
        if (![broadcasterToReceivers objectForKey:oldBroadcasterOrigin]) {
          NSMutableArray<DEWirelessReceiver *> *receivers = [NSMutableArray arrayWithObject:receiver];
          broadcasterToReceivers[oldBroadcasterOrigin] = receivers;
        } else {
          [broadcasterToReceivers[oldBroadcasterOrigin] addObject:receiver];
        }
      }
      // Otherwise, the associated broadcaster is not in a parent container or this container, so do nothing.
    }
  }

  return broadcasterToReceivers;
}

// Finds all of the wireless receivers and global proxy ports associated with a given global wireless broadcaster and stores the list of receivers in a map.  For global broadcasters with the same name and type in different containers, they will map to a different list of wireless receivers/proxy ports.  This means for a given global broadcaster, we only store with it the wireless receivers/ports that read from that specific broadcaster.
- (DEGlobalBroadcasterToReceiversState *)findAllReceivers:(NSArray<NSString *> *)orderedComponents
                                                  parents:
                                                    (NSDictionary<NSString *, NSMutableArray<NSString *> *> *)parents
{
  NSMutableDictionary<DEWirelessReceiverOrigin *, NSMutableArray<DEWirelessReceiver *> *> *broadcasterToReceivers =
    [NSMutableDictionary new];
  NSMutableDictionary<DEWirelessReceiverOrigin *, NSMutableArray<DEWirelessReceiver *> *> *broadcasterToProxyPorts =
    [NSMutableDictionary new];
  NSMutableDictionary<DEGlobalVariableConnection *, DEWirelessReceiverOrigin *> *foundBroadcasters =
    [NSMutableDictionary new];
  for (NSString *prototype in orderedComponents.reverseObjectEnumerator) {
    DEPatchContainer *component =
      [prototype isEqualToString:@"root"] ? self.root : [self documentComponentWithPrototype:prototype];
    broadcasterToReceivers = [self findAllReceiversInContainer:component
                                        broadcasterToReceivers:broadcasterToReceivers
                                             foundBroadcasters:foundBroadcasters
                                                       parents:parents];
    broadcasterToProxyPorts = [self findGlobalProxyPortsInContainer:component
                                            broadcasterToProxyPorts:broadcasterToProxyPorts
                                                  foundBroadcasters:foundBroadcasters
                                                            parents:parents];
  }

  DEGlobalBroadcasterToReceiversState *broadcasterToReceiverState =
    [[DEGlobalBroadcasterToReceiversState alloc] initWithGlobalBroadcasterToProxyPorts:[broadcasterToProxyPorts copy]
                                                       globalBroadcasterToAllReceivers:[broadcasterToReceivers copy]];
  return broadcasterToReceiverState;
}

- (DECascadingGlobalVariableState *)cascadingGlobalVariableState
{
  NSMutableDictionary<NSString *, DEContainerGlobalVariableState *> *containerGlobalVariableState =
    [NSMutableDictionary new];

  // Find the parents of all containers
  NSDictionary<NSString *, NSMutableArray<NSString *> *> *parentDictionary = [self findParentsOfEachContainer];

  // Find all the wireless receivers and proxy ports associated with a global broadcaster
  NSArray<NSString *> *orderedComponents = [self componentPrototypesInDependencyOrder];
  orderedComponents = [orderedComponents arrayByAddingObject:@"root"];
  DEGlobalBroadcasterToReceiversState *globalBroadcasterToReceiversState = [self findAllReceivers:orderedComponents
                                                                                          parents:parentDictionary];

  // Create the containerGlobalVariableState for each component in the composition
  for (DEComponent *subcomponent in self.documentComponents) {
    NSArray<DEWirelessReceiverOrigin *> *availableGlobalWirelessBroadcastersForCurrentContainer =
      [self findAvailableGlobalWirelessBroadcastersForContainer:subcomponent parents:parentDictionary];

    DEContainerGlobalVariableState *containerGlobalVariableStateForSingularComponent =
      [[DEContainerGlobalVariableState alloc]
        initWithAvailableGlobalWirelessBroadcasters:availableGlobalWirelessBroadcastersForCurrentContainer];

    containerGlobalVariableState[subcomponent.prototype] = containerGlobalVariableStateForSingularComponent;
  }
  // Create the containerGlobalVariableState for the root
  NSArray<DEWirelessReceiverOrigin *> *availableGlobalWirelessBroadcastersForRoot =
    [self findAvailableGlobalWirelessBroadcastersForContainer:self.root parents:parentDictionary];

  DEContainerGlobalVariableState *containerGlobalVariableStateForRoot = [[DEContainerGlobalVariableState alloc]
    initWithAvailableGlobalWirelessBroadcasters:availableGlobalWirelessBroadcastersForRoot];

  containerGlobalVariableState[@"root"] = containerGlobalVariableStateForRoot;

  return
    [[DECascadingGlobalVariableState alloc] initWithContainerGlobalVariableStates:containerGlobalVariableState
                                                globalBroadcasterToReceiversState:globalBroadcasterToReceiversState];
}

@end
