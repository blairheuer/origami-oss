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

#import "DEPatchContainer+Selection.h"

#import <DEReportObjC/DEReportObjC.h>
#import <Model/DECommonPatches.h>
#import <Model/DECommonPorts.h>
#import <Model/DEConnectionModel.h>
#import <Model/DELayer+Mutations.h>
#import <Model/DELayer+Utils.h>
#import <Model/DELayerHierarchy.h>
#import <Model/DEPatchContainer+Traversal.h>
#import <Model/DEPatchEditorData.h>
#import <Model/DEPatchGraph.h>
#import <Model/DEPatchModel+Classifications.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEPortBindingModel.h>
#import <Model/DEPortBindingsState.h>
#import <Model/DEPortModel.h>
#import <Model/DEWirelessBroadcastState.h>
#import <Model/NSNumber+DEIdentifier.h>
#import <Utils/NSArray+DAdditions.h>

NS_ASSUME_NONNULL_BEGIN

@implementation DEPatchContainer (Selection)

- (nullable DEBuiltinInstance *)hiddenVectorPatchForBinding:(DEBuiltinInstance *)binding
{
  // Now make sure we also copy hidden patches with the binding
  // Find the first output from the binding
  DEPortModel *output = nil;
  if ([binding isLayerBinding]) {
    output = [binding findOutputPortWithTag:DESplitterPortTagResult];
  } else if ([binding isCombiner]) {
    output = [binding findOutputPortWithTag:DECombinerPortTagOutput];
  }
  if (!output) {
    return nil;
  }

  // Find the patch we are connected to
  DEConnectionModel *connection = [self findConnectionsFromOutputPort:output.identifier].firstObject;
  DEReportMustFixIfNil(connection, @"Connection is nil and not handled, please fix this.");

  // If it's a hidden vector patch add it to the list.
  DEPatchInstance *instance = [self findPatchWithIdentifier:connection.toPatch];
  if (instance.isHiddenVecBindingPatch) {
    return static_cast<DEBuiltinInstance *>(instance);
  }

  return nil;
}

- (NSArray<DEPatchInstance *> *)getAllPatchesToGroupFromSelectedIdentifiers:(NSSet<NSNumber *> *)selection
                                                                 groupLayer:(nullable DELayer *)groupLayer
                                                                 portValues:
                                                                   (DIdentifierDictionary<DEValue *> *)portValues
{
  NSMutableSet<NSNumber *> *allPatchesToGroup = [selection mutableCopy] ?: [NSMutableSet set];
  [allPatchesToGroup unionSet:groupLayer.identifiersInModel];

  for (DEPatchInstance *subpatch in self.patchGraph.patches) {
    NSNumber *subpatchID = @(subpatch.identifier);

    // First, expand the selection to include related bindings / outputs or wireless receivers
    if ([subpatch isLayerBindingOrCombiner] || [subpatch isLayerOutput]) {
      // Add layer bindings if we are grouping into a component and the layer was selected
      const DEIdentifier layerIdentifier = subpatch.editorData.layerId;
      // We group a layer binding if and only if the layer is also being grouped
      if ([allPatchesToGroup containsObject:@(layerIdentifier)]) {
        [allPatchesToGroup addObject:subpatchID];
        if (auto vecPatch = [self hiddenVectorPatchForBinding:static_cast<DEBuiltinInstance *>(subpatch)]) {
          [allPatchesToGroup addObject:@(vecPatch.identifier)];
        }
      } else {
        [allPatchesToGroup removeObject:subpatchID];
      }
    } else if ([subpatch isLocalWirelessReceiver]) {
      // Local wireless broadcasters/receivers are like a splitter cut in half. The cut isn't allowed to span the boundary of
      // a component. We resolve this by always having receivers follow the broadcaster. If the broadcaster is part of
      // the component then all receivers will be as well.

      DEPortModel *receiverPort = [DEWirelessBroadcastState receiverPort:subpatch];
      DEConnectionModel *connection = [self.patchGraph findConnectionToInputPort:receiverPort.identifier];
      if (connection) { // else, the receiver has no broadcaster and requires no special case
        DEIdentifier broadcasterID = connection.fromPatch;
        if ([allPatchesToGroup containsObject:@(broadcasterID)]) {
          [allPatchesToGroup addObject:subpatchID];
        } else {
          [allPatchesToGroup removeObject:subpatchID];
        }
      }
    } else if ([subpatch isGroupInputOrOutput]) {
      // You cannot group inputs or outputs, since they connect to the patch above the currentContainer,
      // so sending them to another level would unravel the very fabric of our universe.
      [allPatchesToGroup removeObject:subpatchID];
    } else if ([self instance:subpatch hasStaticValueReference:portValues toAnyLayerInSelection:selection]) {
      // Check all patches that are using a layer so we include them in the selection.
      [allPatchesToGroup addObject:subpatchID];
    }
  }

  NSMutableArray<DEPatchInstance *> *patchesToGroup = [NSMutableArray arrayWithCapacity:allPatchesToGroup.count];
  for (NSNumber *patchID in allPatchesToGroup) {
    if (DEPatchInstance *patch = [self.patchGraph findPatchWithIdentifier:patchID.deIdentifierValue]) {
      [patchesToGroup addObject:patch];
    }
  }
  return [patchesToGroup copy];
}

@end

NS_ASSUME_NONNULL_END
