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

#import "DEDebugLayerToPatchesCommand.h"

#import <EditorLib/DELayerToPatchesStateManager.h>
#import <Model/DEIdentifier.h>
#import <Model/DEPatchModel+Classifications.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/NSNumber+DEIdentifier.h>

#import "DEEditorViewController+DebugConsole.h"

@implementation DEDebugLayerToPatchesCommand

+ (DDebugCommandDefinition *)commandDefinition
{
  DDebugCommandDefinition *const definition =
    [DDebugCommandDefinition definitionWithInvocationCommand:@"monitor-layer-to-patches"
                                                        type:DDebugCommandTypeDocument
                                                 description:@"Output the info of all patches associated with a layer"];
  return definition;
}

- (DDebugCommandAction)tickWithContext:(id<DDebugExecutionContext>)context output:(id<DDebugConsoleOutput>)output
{
  // Update!
  [output clearScreen];
  auto *const layerToPatchesState = self.editorViewController.layerToPatchesStateManager.layerToPatchesState;
  for (NSNumber *layerId in [layerToPatchesState layerIdsWithAssociatedPatches]) {
    [self _printAssociatedPatchesForLayer:layerId.deIdentifierValue context:context output:output];
  }
  [self _printAssociatedPatchesForInvalidLayerWithContext:context output:output];

  return DDebugCommandActionContinue;
}

- (void)_printAssociatedPatchesForInvalidLayerWithContext:(id<DDebugExecutionContext>)context
                                                   output:(id<DDebugConsoleOutput>)output
{
  [output writeInfo:@"\nAssociated patches for invalid layer"];
  auto *const layerToPatchesState = self.editorViewController.layerToPatchesStateManager.layerToPatchesState;
  for (NSNumber *identifier : [layerToPatchesState associatedPatchIdsForInvalidLayer]) {
    DEPatchInstance *const patch =
      [self.editorViewController.currentContainer findPatchWithIdentifier:identifier.deIdentifierValue];
    [self _printAssociatedPatch:patch context:context output:output];
  }
}

- (void)_printAssociatedPatchesForLayer:(DEIdentifier)layerIdentifier
                                context:(id<DDebugExecutionContext>)context
                                 output:(id<DDebugConsoleOutput>)output
{
  DEPatchInstance *const layer = [self.editorViewController.currentContainer findPatchWithIdentifier:layerIdentifier];
  if (!layer) {
    [output writeError:@"Tried to list associated patches for layer %llu but layer was not found!", layerIdentifier];
    return;
  }

  // Title for this layer
  [output writeInfo:@"\nAssociated patches for %@ (%llu)", layer.name, layer.identifier];

  auto *const layerToPatchesState = self.editorViewController.layerToPatchesStateManager.layerToPatchesState;
  for (NSNumber *identifier : [layerToPatchesState associatedPatchIdsForLayerId:layer.identifier]) {
    DEPatchInstance *const patch =
      [self.editorViewController.currentContainer findPatchWithIdentifier:identifier.deIdentifierValue];
    [self _printAssociatedPatch:patch context:context output:output];
  }
}

- (void)_printAssociatedPatch:(DEPatchInstance *)patch
                      context:(id<DDebugExecutionContext>)context
                       output:(id<DDebugConsoleOutput>)output
{
  NSString *patchType;
  if (patch.isLayerBinding) {
    patchType = @"Layer blue binding patch";
  } else if (patch.isLayerOutput) {
    patchType = @"Layer output patch";
  } else if (patch.isInteraction) {
    patchType = @"Interaction patch";
  } else {
    patchType = @"Other patch (with at least one layer port pointing to the layer)";
  }

  [output writeCommand:@"Patch name: %@, patch id: %llu, patch type: %@", patch.name, patch.identifier, patchType];
}

@end
