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

#import "DEEditorFocus+AfterDeletion.h"

#import <Model/DEConnectionModel.h>
#import <Model/DELayer.h>
#import <Model/DELayerHierarchy.h>
#import <Model/DEPatchEditorData.h>
#import <Model/DEPatchGraph.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/DEPortEditorData.h>
#import <Model/DEPortModel.h>

#import "DEEditorFocus+Constructors.h"
#import "DEEditorFocus+Selection.h"

NS_ASSUME_NONNULL_BEGIN

@implementation DEEditorFocus (AfterDeletion)

- (DEEditorFocus *)findFocusAfterDeletingPatches:(NSArray<NSNumber *> *)allDeletedPatches
                              inCurrentContainer:(DEPatchContainer *)currentContainer
{
  DEPatchSelectionType selectionType = [DEEditorFocus selectionTypeForPatchSelection:self.selectedPatches
                                                                  inCurrentContainer:currentContainer];
  return [self _findFocusAfterDeletingPatches:allDeletedPatches
                            withSelectionType:selectionType
                           inCurrentContainer:currentContainer];
}

- (DEEditorFocus *)_findFocusAfterDeletingPatches:(NSArray<NSNumber *> *)allDeletedPatches
                                withSelectionType:(DEPatchSelectionType)selectionType
                               inCurrentContainer:(DEPatchContainer *)currentContainer
{
  // Determine what to focus after deleting the selection.
  __block DEEditorFocus *focus;

  if (selectionType == DEPatchSelectionNormalPatches) {
    focus = [self _findFocusAfterDeletingPatches:allDeletedPatches inCurrentContainer:currentContainer];
  } else if (selectionType == DEPatchSelectionLayerPatches) {
    focus = [self _findFocusAfterDeletingLayers:allDeletedPatches inCurrentContainer:currentContainer];
  } else {
    focus = [DEEditorFocus graph];
  }

  if (focus.target == DEEditorFocusTargetInputPortDot || focus.target == DEEditorFocusTargetOutputPortDot) {
    // Check if this port is actually visible. If not then just focus the patch instead
    // as we sometimes make assumptions about the position of a port and if it's hidden we don't have that information
    [currentContainer findPortIdentifier:focus.selectedPort
                               withBlock:^(DEPortModel *port, DEPatchInstance *owner, BOOL isInput, NSUInteger idx) {
                                 if (port.editorData.hidden) {
                                   focus = [DEEditorFocus graphPatch:owner.identifier];
                                 }
                               }];
  }

  return focus;
}

- (DEEditorFocus *)_findFocusAfterDeletingLayers:(NSArray<NSNumber *> *)layerIds
                              inCurrentContainer:(DEPatchContainer *)currentContainer
{
  NSSet<NSNumber *> *layerSet = [NSSet setWithArray:layerIds];

  if (DELayer *newSelection = [currentContainer.layerHierarchy findNewSelectionAfterDeletingLayers:layerSet]) {
    return [DEEditorFocus layerPatch:newSelection.identifier];
  } else {
    return [DEEditorFocus layers];
  }
}

- (DEEditorFocus *)_findFocusAfterDeletingPatches:(NSArray<NSNumber *> *)selectedPatches
                               inCurrentContainer:(DEPatchContainer *)currentContainer
{
  // Find the patch and only return if a non-hidden graph patch.
  DEPatchInstance * (^findNonHiddenGraphPatch)(DEIdentifier) = ^DEPatchInstance *(DEIdentifier patchID) {
    DEPatchInstance *patchInstance = [currentContainer findPatchWithIdentifier:patchID];
    if (patchInstance && patchInstance.type == DEPatchTypeNormal && !patchInstance.editorData.hidden) {
      return patchInstance;
    }
    return nil;
  };

  // First, find all output ports connected to our input ports. Arbitrarily take the first one on a normal patch.
  NSArray<DEConnectionModel *> *inboundConnections =
    [currentContainer.patchGraph inboundConnectionsForSubpatches:selectedPatches];
  for (DEConnectionModel *inboundConnection in inboundConnections) {
    // Check if the connection comes from a non-hidden graph patch.
    if (DEPatchInstance *patch = findNonHiddenGraphPatch(inboundConnection.fromPatch)) {
      // Check that the output port on the source patch is not hidden.
      DEPortModel *port = [patch findOutputPort:inboundConnection.fromPort];
      if (port && !port.editorData.hidden) {
        // Connection comes from a non-hidden output port on a non-hidden graph patch, so focus that port!
        return [DEEditorFocus graphPort:inboundConnection.fromPort onPatch:inboundConnection.fromPatch isInput:NO];
      }
    }
  }

  // Next, find all input ports connected to our output ports. Arbitrarily take the first one on a normal patch.
  NSArray<DEConnectionModel *> *outboundConnections =
    [currentContainer.patchGraph outboundConnectionsForSubpatches:selectedPatches];
  for (DEConnectionModel *outboundConnection in outboundConnections) {
    // Check if this connection goes to a non-hidden graph patch.
    if (DEPatchInstance *patch = findNonHiddenGraphPatch(outboundConnection.toPatch)) {
      // Check that the input port on the destination patch is not hidden.
      DEPortModel *port = [patch findInputPort:outboundConnection.toPort];
      if (port && !port.editorData.hidden) {
        // Connection goes to a non-hidden input port on a non-hidden graph patch, so focus that port!
        return [DEEditorFocus graphPort:outboundConnection.toPort onPatch:outboundConnection.toPatch isInput:YES];
      }
    }
  }

  // Default to focusing the graph if no valid connections to follow.
  return [DEEditorFocus graph];
}

@end

NS_ASSUME_NONNULL_END
