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

#import "DEWirelessReceiverOrigin+GlobalVariables.h"

#import <DEReportObjC/DEReportObjC.h>
#import <Model/DEComposition.h>
#import <Model/DEPatchModel+Classifications.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEPatchModel+Utils.h>
#import <Model/DEPortModel.h>
#import <Model/DETypeInfo+Factories.h>

@implementation DEWirelessReceiverOrigin (GlobalVariables)

- (NSString *)getNameOfWirelessReceiverOrigin
{
  __block NSString *name = @"";
  [self
    matchLocalBroadcaster:^(NSString *broadcasterPatchName, DEIdentifier broadcasterPatchIdentifier) {
      name = broadcasterPatchName;
    }
    globalBroadcaster:^(NSString *broadcasterPatchName, DETypeInfo *broadcasterPatchTypeInfo, NSString *container) {
      name = broadcasterPatchName;
    }
    exposedPort:^(NSString *portName, DETypeInfo *portTypeInfo, NSString *container) {
      name = portName;
    }];

  return name;
}

- (NSString *)getContainerOfWirelessReceiverOrigin
{
  __block NSString *containerName = @"";
  [self
    matchLocalBroadcaster:^(NSString *broadcasterPatchName, DEIdentifier broadcasterPatchIdentifier) {
      // For local broadcasters, there is no container stored.
    }
    globalBroadcaster:^(NSString *broadcasterPatchName, DETypeInfo *broadcasterPatchTypeInfo, NSString *container) {
      containerName = container;
    }
    exposedPort:^(NSString *portName, DETypeInfo *portTypeInfo, NSString *container) {
      containerName = container;
    }];

  return containerName;
}

- (DEIdentifier)getIdentifierOfGlobalWirelessReceiverOrigin:(DEComposition *)composition
{
  __block DEIdentifier broadcasterIdentifier = DEIdentifierInvalid;
  [self
    matchLocalBroadcaster:nil
        globalBroadcaster:^(NSString *broadcasterPatchName, DETypeInfo *broadcasterPatchTypeInfo, NSString *container) {
          // If the receiver origin is global, find the patch in the container and return the identifier
          DEPatchContainer *broadcasterContainer = [container isEqualToString:@"root"]
            ? composition.root
            : [composition documentComponentWithPrototype:container];
          for (DEPatchInstance *subpatch in broadcasterContainer.patchGraph.patches) {
            // Confirm that the broadcaster has outgoing connections
            if (subpatch.outputs.count == 0) {
              continue;
            }
            if (subpatch.isGlobalWirelessBroadcaster && [subpatch.name isEqualToString:broadcasterPatchName] &&
                [subpatch.outputs[0].typeInfo isEqual:broadcasterPatchTypeInfo] &&
                [broadcasterContainer.patchGraph hasConnectionFromOutputPort:subpatch.outputs[0].identifier]) {
              broadcasterIdentifier = subpatch.identifier;
              break;
            }
          }
        }
              exposedPort:nil];
  return broadcasterIdentifier;
}

- (DEIdentifier)getIdentifierOfLocalWirelessReceiverOrigin
{
  __block DEIdentifier broadcasterIdentifier = DEIdentifierInvalid;
  [self
    matchLocalBroadcaster:^(NSString *broadcasterPatchName, DEIdentifier broadcasterPatchIdentifier) {
      broadcasterIdentifier = broadcasterPatchIdentifier;
    }
    globalBroadcaster:^(NSString *broadcasterPatchName, DETypeInfo *broadcasterPatchTypeInfo, NSString *container) {
      // If the receiver origin is global, there is no identifier to set.
    }
    exposedPort:^(NSString *portName, DETypeInfo *portTypeInfo, NSString *container) {
      // If the receiver origin is an input port, there is no identifier to set.
    }];

  return broadcasterIdentifier;
}

- (DETypeInfo *)getTypeOfWirelessReceiverOrigin
{
  __block DETypeInfo *broadcasterTypeInfo = [DETypeInfo typeInfoWithType:DEValueType::FLOAT];
  [self
    matchLocalBroadcaster:^(NSString *broadcasterPatchName, DEIdentifier broadcasterPatchIdentifier) {
      // If the receiver origin is local, there is no type info to set.
    }
    globalBroadcaster:^(NSString *broadcasterPatchName, DETypeInfo *broadcasterPatchTypeInfo, NSString *container) {
      broadcasterTypeInfo = broadcasterPatchTypeInfo;
    }
    exposedPort:^(NSString *portName, DETypeInfo *portTypeInfo, NSString *container) {
      broadcasterTypeInfo = portTypeInfo;
    }];

  return broadcasterTypeInfo;
}

- (BOOL)isSelected:(DEWirelessReceiverOrigin *)knownReceiverOrigin
{
  __block BOOL selected = NO;
  [knownReceiverOrigin
    matchLocalBroadcaster:^(NSString *broadcasterPatchName, DEIdentifier broadcasterPatchIdentifier) {
      // Selected for local broadcasters if our patch identifiers match
      selected = [self getIdentifierOfLocalWirelessReceiverOrigin] == broadcasterPatchIdentifier;
    }
    globalBroadcaster:^(NSString *broadcasterPatchName, DETypeInfo *broadcasterPatchTypeInfo, NSString *container) {
      // Selected for global broadcasters if our patch name and type match
      selected = [broadcasterPatchName isEqualToString:[self getNameOfWirelessReceiverOrigin]] &&
        [broadcasterPatchTypeInfo isEqual:[self getTypeOfWirelessReceiverOrigin]];
    }
    exposedPort:^(NSString *portName, DETypeInfo *portTypeInfo, NSString *container) {
      // Selected for input port if the name and type match
      selected = [portName isEqualToString:[self getNameOfWirelessReceiverOrigin]] &&
        [portTypeInfo isEqual:[self getTypeOfWirelessReceiverOrigin]];
    }];
  return selected;
}

- (BOOL)isValid:(nullable DEWirelessReceiverOrigin *)knownReceiverOrigin
{
  // Get the name of the wireless broadcaster you are comparing to the known receiver origin.
  NSString *wirelessBroadcasterToCompareName = [self getNameOfWirelessReceiverOrigin];

  // Get the type info of the wireless broadcaster you are comparing to the known receiver origin.
  DETypeInfo *wirelessBroadcasterToCompareTypeInfo = [self getTypeOfWirelessReceiverOrigin];

  // Get the identifier of the wireless broadcaster you are comparing to the known receiver origin.
  DEIdentifier wirelessBroadcasterToCompareIdentifier = [self getIdentifierOfLocalWirelessReceiverOrigin];

  // Check if the wireless broadcast choice is the broadcaster that the receiver is connected to
  __block BOOL connectedToBroadcaster = NO;
  [knownReceiverOrigin
    matchLocalBroadcaster:^(NSString *broadcasterPatchName, DEIdentifier broadcasterPatchIdentifier) {
      connectedToBroadcaster = broadcasterPatchIdentifier == wirelessBroadcasterToCompareIdentifier;
    }
    globalBroadcaster:^(NSString *broadcasterPatchName, DETypeInfo *broadcasterPatchTypeInfo, NSString *container) {
      connectedToBroadcaster = [broadcasterPatchName isEqualToString:wirelessBroadcasterToCompareName] &&
        [broadcasterPatchTypeInfo isEqual:wirelessBroadcasterToCompareTypeInfo];
    }
    exposedPort:^(NSString *portName, DETypeInfo *portTypeInfo, NSString *container) {
      connectedToBroadcaster = [portName isEqualToString:wirelessBroadcasterToCompareName] &&
        [portTypeInfo isEqual:wirelessBroadcasterToCompareTypeInfo];
    }];
  // If a broadcaster has no name or the default name then we don't show it - unless it was already connected somehow
  if (wirelessBroadcasterToCompareName.length == 0 ||
      [wirelessBroadcasterToCompareName isEqualToString:defaultPatchTitle]) {
    DECReportMustFixIf(connectedToBroadcaster, @"Wireless receiver has no/default name but has connection!");
    return NO;
  }
  return YES;
}

@end
