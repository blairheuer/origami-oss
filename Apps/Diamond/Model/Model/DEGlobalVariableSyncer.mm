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

#import "DEGlobalVariableSyncer.h"

#import <Model/DEConnectionModel+Utils.h>
#import <Model/DEGlobalVariableConnection.h>
#import <Model/DEGlobalVariableTarget.h>
#import <Model/DEPatchGraph.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPatchModel+Classifications.h>
#import <Model/DEPatchModel+Mutations.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEPortEditorData.h>
#import <Model/DEPortModel.h>
#import <Model/DETypeInfo.h>
#import <Model/DEWirelessBroadcastState.h>
#import <Utils/NSArray+DAdditions.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DEGlobalVariableSyncer

// Sees if there is an associated exposed port on the current container for the given receiver
// If there is such an input, that port is returned
static DEPortModel *_Nullable inputPortOnPatchForReceiver(DEPatchContainer *patch,
                                                          NSString *receiverName,
                                                          DETypeInfo *receiverTypeInfo)
{
  for (DEPortModel *inputPort in patch.inputs) {
    // Find the port with the matching name and type and is set as a global variable proxy
    if ([inputPort.name isEqualToString:receiverName] && [inputPort.typeInfo isEqual:receiverTypeInfo] &&
        inputPort.editorData.globalVariableProxy) {
      return inputPort;
    }
  }
  return nil;
}

// This adds the given input port to the component and makes a connection between the new input port and the given wireless receiver.
// Note that this should only be used to add hidden input ports exposed for handling global wireless broadcasters and receivers.
+ (__kindof DEPatchContainer *)modelByAddingComponentInputPort:(DEPortModel *)inputPort
                                                       toPatch:(DEPatchContainer *)patchContainer
                                           connectedToReceiver:(DEIdentifier)receiverID
                                                      withPort:(DEIdentifier)receiverPortID
{
  // Add the input port to the current patch
  patchContainer = [patchContainer modelWithInputs:[patchContainer.inputs arrayByAddingObject:inputPort]];

  DEConnectionModel *connectionToPort = [DEConnectionModel modelWithFromPortIdentifier:inputPort.identifier
                                                                     ofPatchIdentifier:patchContainer.identifier
                                                                      toPortIdentifier:receiverPortID
                                                                     ofPatchIdentifier:receiverID];

  return [patchContainer modelByAddingConnection:connectionToPort];
}

+ (BOOL)globalProxyPortsChanged:(NSArray<DEPortModel *> *)oldInputs updatedPorts:(NSArray<DEPortModel *> *)newInputs
{
  // See if the current container has changes to its global variable proxy ports
  NSArray<DEPortModel *> *oldProxyPorts = [oldInputs filter:^BOOL(DEPortModel *port) {
    return port.editorData.globalVariableProxy;
  }];
  NSArray<DEPortModel *> *newProxyPorts = [newInputs filter:^BOOL(DEPortModel *port) {
    return port.editorData.globalVariableProxy;
  }];

  // Either there are a different number of global proxy ports or the ports themselves have changed
  return ![newProxyPorts isEqualToArray:oldProxyPorts];
}

+ (__kindof DEPatchContainer *)syncGlobalVariables:(__kindof DEPatchContainer *)patch
{
  NSMutableDictionary<DEGlobalVariableConnection *, DEPatchInstance *> *globalWirelessBroadcasters =
    [NSMutableDictionary new];
  NSMutableDictionary<DEGlobalVariableTarget *, DEGlobalVariableConnection *> *wirelessReceivers =
    [NSMutableDictionary new];

  DEPatchContainer *newCurrent = patch;

  // Find the global broadcasters and receivers in this container
  for (DEPatchInstance *subpatch in patch.patchGraph.patches) {
    if ([subpatch isGlobalWirelessBroadcaster]) {
      DEPortModel *broadcasterPort = [subpatch wirelessBroadcasterPort];
      DEGlobalVariableConnection *connection =
        [[DEGlobalVariableConnection alloc] initWithPatchName:subpatch.name patchTypeInfo:broadcasterPort.typeInfo];
      globalWirelessBroadcasters[connection] = subpatch;
    } else if ([subpatch isGlobalWirelessReceiver]) {
      // Find the port for the current receiver
      DEPortModel *receiverPort = [DEWirelessBroadcastState receiverPort:subpatch];

      DEGlobalVariableConnection *connection =
        [[DEGlobalVariableConnection alloc] initWithPatchName:subpatch.name patchTypeInfo:receiverPort.typeInfo];
      DEGlobalVariableTarget *target = [[DEGlobalVariableTarget alloc] initWithPatchIdentifier:subpatch.identifier
                                                                                portIdentifier:receiverPort.identifier];
      wirelessReceivers[target] = connection;
    } else if ([subpatch isComponent]) {
      // Search the exposed ports on this component for any that are labeled as a global variable proxy
      for (DEPortModel *port in subpatch.inputs) {
        if (port.editorData.globalVariableProxy) {
          // Add the port as if it were a wireless receiver
          DEGlobalVariableConnection *connection = [[DEGlobalVariableConnection alloc] initWithPatchName:port.name
                                                                                           patchTypeInfo:port.typeInfo];
          DEGlobalVariableTarget *target = [[DEGlobalVariableTarget alloc] initWithPatchIdentifier:subpatch.identifier
                                                                                    portIdentifier:port.identifier];
          wirelessReceivers[target] = connection;
        }
      }
    }
  }

  for (DEGlobalVariableTarget *keyTarget in wirelessReceivers) {
    DEPatchInstance *broadcaster = [globalWirelessBroadcasters objectForKey:wirelessReceivers[keyTarget]];
    // Check for previous incoming connections
    DEConnectionModel *existingConnection = [patch findConnectionToInputPort:keyTarget.portIdentifier];
    // See if an input port for this receiver already exists
    DEGlobalVariableConnection *wirelessReceiverValue = wirelessReceivers[keyTarget];

    if (broadcaster != nil) {
      // There exists a corresponding global wireless broadcaster
      // See if the global receiver already has a connection
      if (existingConnection) {
        DEPatchInstance *fromPatch = [patch findPatchWithIdentifier:existingConnection.fromPatch];
        // Confirm that the connection is correct
        if (![fromPatch isEqual:broadcaster]) {
          // Delete the previous incorrect connection
          newCurrent = [newCurrent modelByDeletingConnection:existingConnection];
        } else {
          // If there is already an incoming connection to the correct broadcaster, continue to the next receiver in the map
          continue;
        }
      }
      // Create a connection
      DEPortModel *broadcasterPort = [broadcaster wirelessBroadcasterPort];
      DEConnectionModel *newConnection = [DEConnectionModel modelWithFromPortIdentifier:broadcasterPort.identifier
                                                                      ofPatchIdentifier:broadcaster.identifier
                                                                       toPortIdentifier:keyTarget.portIdentifier
                                                                      ofPatchIdentifier:keyTarget.patchIdentifier];

      newCurrent = [newCurrent modelByAddingConnection:newConnection];
    } else if (DEPortModel *existingPort = inputPortOnPatchForReceiver(
                 newCurrent, wirelessReceiverValue.patchName, wirelessReceiverValue.patchTypeInfo)) {
      if (existingConnection) {
        // Make sure the existing connection is with the correct port
        if (existingConnection.fromPort == existingPort.identifier) {
          // Connection is correct
          continue;
        } else {
          // Connection is incorrect so remove it
          newCurrent = [newCurrent modelByDeletingConnection:existingConnection];
        }
      }
      // Create a new connection to the existing port
      DEConnectionModel *newConnection = [DEConnectionModel modelWithFromPortIdentifier:existingPort.identifier
                                                                      ofPatchIdentifier:patch.identifier
                                                                       toPortIdentifier:keyTarget.portIdentifier
                                                                      ofPatchIdentifier:keyTarget.patchIdentifier];
      newCurrent = [newCurrent modelByAddingConnection:newConnection];
    } else {
      // Remove any existing connection if there is no broadcaster and no exposed port
      if (existingConnection) {
        newCurrent = [newCurrent modelByDeletingConnection:existingConnection];
      }
      // If we are at the root, then do nothing because a broadcaster was not found
      if ([patch isRoot]) {
        continue;
      }

      // Add an exposed input to the current container

      DEPatchInstance *wirelessReceiver = [patch findPatchWithIdentifier:keyTarget.patchIdentifier];
      __block DEPortModel *receiverPort = nil;
      if (!wirelessReceiver || ![wirelessReceiver isWirelessReceiver]) {
        // This is an exposed input port that we are making a connection to
        [patch.patchGraph
          findPortWithIdentifier:keyTarget.portIdentifier
                  withFoundBlock:^(DEPortModel *port, DEPatchInstance *owner, BOOL isInput, NSUInteger idx) {
                    receiverPort = port;
                  }];
      } else {
        receiverPort = [DEWirelessBroadcastState receiverPort:wirelessReceiver];
      }

      // Note that we must set the loop behavior to passthrough so that if the global variable
      // has a loop, it will not loop components, but be read as is inside.
      const DEPortLoopBehavior loopBehavior = DEPortLoopBehavior::InputPassthrough;

      DEPortModel *newInput = [[DEPortModel alloc]
         initWithName:wirelessReceiverValue.patchName
           identifier:DEIdentifierCreate()
                  tag:DEIdentifierCreate()
             typeInfo:wirelessReceiverValue.patchTypeInfo
         defaultValue:receiverPort.defaultValue
           editorData:[[[DEPortEditorData defaultEditorData] withGlobalVariableProxy:YES] withHidden:YES]
         loopBehavior:loopBehavior
        virtualPortID:DEIdentifierInvalid];

      // Add the new input port to the component and connect it to the appropriate global wireless receiver
      newCurrent = [self modelByAddingComponentInputPort:newInput
                                                 toPatch:newCurrent
                                     connectedToReceiver:keyTarget.patchIdentifier
                                                withPort:keyTarget.portIdentifier];
    }
  }

  // After all new connections are made and old connections are removed, go through the ports and only keep the global proxy inputs that are in use
  NSArray<DEPortModel *> *updatedInputs = [newCurrent.inputs filter:^BOOL(DEPortModel *port) {
    // Keep all normal inputs
    if (!port.editorData.globalVariableProxy) {
      return YES;
    }
    // Keep global variable proxy inputs only if they have an outgoing connection
    return [newCurrent.patchGraph hasConnectionFromOutputPort:port.identifier];
  }];

  // Update inputs if any were removed
  if (updatedInputs.count != newCurrent.inputs.count) {
    newCurrent = [newCurrent modelWithInputs:updatedInputs];
  }

  // Return the modified patch instance
  return newCurrent;
}

@end

NS_ASSUME_NONNULL_END
