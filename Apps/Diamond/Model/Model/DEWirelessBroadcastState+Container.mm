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

#import "DEWirelessBroadcastState+Container.h"

#import <DEReportObjC/DEReportObjC.h>
#import <Model/DECascadingGlobalVariableState.h>
#import <Model/DEComposition+GlobalVariables.h>
#import <Model/DEConnectionModel.h>
#import <Model/DEContainerGlobalVariableState.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPatchModel+Classifications.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEPortModel.h>
#import <Model/DEWirelessReceiverOrigin+GlobalVariables.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DEWirelessBroadcastState (Container)

+ (instancetype)stateForContainer:(DEPatchContainer *const)currentContainer composition:(DEComposition *)composition
{
  // Update the state of global variables in the composition
  NSString *containerPrototype = currentContainer.isRoot ? @"root" : currentContainer.prototype;
  DECascadingGlobalVariableState *cascadingGlobalVariableState = [composition cascadingGlobalVariableState];
  NSArray<DEWirelessReceiverOrigin *> *availableGlobalWirelessBroadcasters =
    cascadingGlobalVariableState.containerGlobalVariableStates[containerPrototype].availableGlobalWirelessBroadcasters;
  // Builds up a DEWirelessBroadcastState by looking for all local wireless broadcasters, global wireless broadcasters, and receivers,
  // storing a list of local broadcaster patches, global broadcaster patches, and a map of receivers to their broadcaster.
  NSMutableArray<DEWirelessReceiverOrigin *> *localBroadcasters = [NSMutableArray new];
  NSMutableDictionary<NSNumber *, DEWirelessReceiverOrigin *> *receiverToBroadcasterMap = [NSMutableDictionary new];

  for (DEPatchInstance *patch in currentContainer.patchGraph.patches) {
    if ([patch isLocalWirelessBroadcaster]) {
      [localBroadcasters
        addObject:[DEWirelessReceiverOrigin
                    localBroadcasterWithBroadcasterPatchName:patch.name
                                  broadcasterPatchIdentifier:patch.identifier]]; // add all local broadcasters
    } else if ([patch isWirelessReceiver]) {
      // Process wireless receivers
      DEPortModel *port = [DEWirelessBroadcastState receiverPort:patch];
      DEConnectionModel *connection = [currentContainer findConnectionToInputPort:port.identifier];
      if (connection) {
        // See what is connected. It may be a broadcaster or it may be a variable receiver
        DEPatchInstance *fromPatch = [currentContainer findPatchWithIdentifier:connection.fromPatch];
        BOOL connectedToContainer = NO;
        if (!fromPatch) {
          // See if the receiver is connected to an exposed port on the current container
          if (connection.fromPatch == currentContainer.identifier) {
            connectedToContainer = YES;
          } else {
            DEReportMustFix(@"Failed to find a patch for a connected to a variable receiver, this is likely a bug!");
            continue;
          }
        }

        if (![patch isGlobalWirelessReceiver]) {
          if ([fromPatch isWirelessBroadcaster]) {
            receiverToBroadcasterMap[@(patch.identifier)] =
              [DEWirelessReceiverOrigin localBroadcasterWithBroadcasterPatchName:fromPatch.name
                                                      broadcasterPatchIdentifier:connection.fromPatch];
          }
        } else {
          // Check that the receiver is connected to either a broadcaster or an exposed port on the current container
          if (connectedToContainer) {
            // Update the dictionary to associate this receiver with an exposed input port
            receiverToBroadcasterMap[@(patch.identifier)] =
              [DEWirelessReceiverOrigin exposedPortWithPortName:patch.name
                                                   portTypeInfo:port.typeInfo
                                                      container:currentContainer.prototype];
          } else if ([fromPatch isWirelessBroadcaster]) {
            // Update the dictionary to associate this receiver with a global broadcaster
            receiverToBroadcasterMap[@(patch.identifier)] =
              [DEWirelessReceiverOrigin globalBroadcasterWithBroadcasterPatchName:fromPatch.name
                                                         broadcasterPatchTypeInfo:fromPatch.inputs[0].typeInfo
                                                                        container:currentContainer.prototype];
          } else {
            DEReportMustFix(@"Wireless receiver is connected to an unhandled patch.");
          }
        }
      }
    }
  }

  // Return our new state
  return [DEWirelessBroadcastState stateWithLocalBroadcasterPatches:localBroadcasters
                                           globalBroadcasterPatches:availableGlobalWirelessBroadcasters
                                           receiverToBroadcasterMap:receiverToBroadcasterMap];
}

@end

NS_ASSUME_NONNULL_END
