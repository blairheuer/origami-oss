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

#import "DEContainerDiff+GlobalVariables.h"

#import <Model/DEGlobalVariableSyncer.h>
#import <Model/DEInstanceDiff.h>
#import <Model/DEPatchGraph.h>
#import <Model/DEPatchGraphDiff.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPatchModel+Classifications.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEPortEditorData.h>
#import <Model/DEPortModel.h>
#import <Model/DETypeInfo.h>
#import <Model/DEWirelessBroadcastState.h>
#import <Utils/NSArray+DAdditions.h>

@implementation DEContainerDiff (GlobalVariables)

- (BOOL)changesRequireGlobalVariableSync
{
  // Check for the following mutation scenarios

  // Check inserted patches
  for (DEPatchInstance *newPatch in self.patchGraphDiff.insertedPatchInstances) {
    // Inserted global wireless receivers or global wireless broadcasters require a global variable sync
    if (newPatch.isGlobalWirelessReceiver || newPatch.isGlobalWirelessBroadcaster) {
      return YES;
    }

    if ([newPatch isComponent]) {
      // New subcomponent inserted with global proxy ports requires a global variable sync
      const BOOL hasProxyPorts = [newPatch.inputs any:^BOOL(DEPortModel *port) {
        return port.editorData.globalVariableProxy;
      }];
      if (hasProxyPorts) {
        return YES;
      }
    }
  }

  // Check deleted patches
  for (DEPatchInstance *removedPatch in self.patchGraphDiff.deletedPatchInstances) {
    // Removed global wireless receivers or global wireless broadcasters require a global variable sync
    if (removedPatch.isGlobalWirelessReceiver || removedPatch.isGlobalWirelessBroadcaster) {
      return YES;
    }

    // Subcomponent with global proxy ports removed requires a global variable sync
    if ([removedPatch isComponent]) {
      const BOOL hasProxyPorts = [removedPatch.inputs any:^BOOL(DEPortModel *port) {
        return port.editorData.globalVariableProxy;
      }];
      if (hasProxyPorts) {
        return YES;
      }
    }
  }

  // Check changed patches
  for (DEInstanceDiff *instanceDiff in self.patchGraphDiff.changedPatches) {
    DEPatchInstance *oldPatch = instanceDiff.oldInstance;
    DEPatchInstance *updatedPatch = instanceDiff.updatedInstance;

    // Global broadcasters/receivers that change their name require a global variable sync
    if ((updatedPatch.isGlobalWirelessBroadcaster || updatedPatch.isGlobalWirelessReceiver) &&
        ![oldPatch.name isEqualToString:updatedPatch.name]) {
      return YES;
    }

    // Global broadcasters/receivers that change their type require a global variable sync
    if (updatedPatch.isGlobalWirelessBroadcaster) {
      DEPortModel *newBroadcasterPort = [updatedPatch wirelessBroadcasterPort];
      DEPortModel *oldBroadcasterPort = [oldPatch wirelessBroadcasterPort];
      if (![newBroadcasterPort.typeInfo isEqual:oldBroadcasterPort.typeInfo]) {
        return YES;
      }
    } else if (updatedPatch.isGlobalWirelessReceiver) {
      DEPortModel *newReceiverPort = [DEWirelessBroadcastState receiverPort:updatedPatch];
      DEPortModel *oldReceiverPort = [DEWirelessBroadcastState receiverPort:oldPatch];
      if (![newReceiverPort.typeInfo isEqual:oldReceiverPort.typeInfo]) {
        return YES;
      }
    }

    // Wireless broadcasters that changed scope require a global variable sync
    if ((updatedPatch.isGlobalWirelessBroadcaster && oldPatch.isLocalWirelessBroadcaster) ||
        (updatedPatch.isLocalWirelessBroadcaster && oldPatch.isGlobalWirelessBroadcaster)) {
      return YES;
    }

    // Wireless receivers that changed scope require a global variable sync
    if ((updatedPatch.isGlobalWirelessReceiver && oldPatch.isLocalWirelessReceiver) ||
        (updatedPatch.isLocalWirelessReceiver && oldPatch.isGlobalWirelessReceiver)) {
      return YES;
    }

    // Components with changed global proxy ports require a global variable sync
    if ([(DEPatchInstance *)updatedPatch isComponent] &&
        [DEGlobalVariableSyncer globalProxyPortsChanged:oldPatch.inputs updatedPorts:updatedPatch.inputs]) {
      return YES;
    }
  }

  return NO;
}

@end
