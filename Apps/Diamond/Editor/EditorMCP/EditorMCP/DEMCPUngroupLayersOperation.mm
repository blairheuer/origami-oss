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

#import "DEMCPUngroupLayersOperation.h"

#import <EditorLib/DEInsertionModel+Mutations.h>
#import <EditorLib/DEModelController.h>
#import <EditorLib/DEModelController+LayerMeasurement.h>
#import <EditorLib/DERendererInspector+Utils.h>
#import <EditorMCP/DEMCPEditRun.h>
#import <EditorMCP/DEMCPLayerPlacement.h>
#import <EditorMCP/DEMCPPatchLocation.h>
#import <EditorModel/DEInsertionModel.h>
#import <Model/DELayer.h>
#import <Model/DELayerHierarchy.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPatchModel+Classifications.h>
#import <Model/DEPatchModel+Search.h>
#import <Model/NSNumber+DEIdentifier.h>

NS_ASSUME_NONNULL_BEGIN

DERendererInspector *_Nullable DEMCPCanvasInspector(NSString *operation,
                                                    NSArray<NSNumber *> *layers,
                                                    DEPatchContainer *container,
                                                    DEMCPEditRun *run)
{
  DERendererInspector *const canvasInspector = [run isContainerOnScreen:container] ? run.canvasInspector : nil;
  // The canvas measures the document as it was before this call; the engine lays out what it holds now.
  DERendererInspector *const inspector =
    [run.modelController rendererInspector:run.insertionCount == 0 ? canvasInspector : nil
                           measuringLayers:layers
                               inContainer:container]
    ?: canvasInspector;
  if (!inspector) {
    [run
      addNote:
        [NSString
          stringWithFormat:
            @"%@ measured nothing, because the canvas does not show %@ (as in the editor, a group "
             "made then has no size, at 0,0): set the layers' Position and Size, or show the container first next time.",
            operation,
            DEMCPContainerKey(container)]];
  } else if (inspector == canvasInspector && run.insertionCount > 0) {
    [run addNote:[NSString
                   stringWithFormat:@"%@ measured the canvas as it was before this call, so layers this call added or "
                                     "changed measured as before (or with no size): check their Position and Size.",
                                    operation]];
  }
  return inspector;
}

@implementation DEMCPUngroupLayersOperation

- (NSString *)name
{
  return @"ungroupLayers";
}

- (nullable NSString *)applyOperation:(NSDictionary<NSString *, id> *)operation
                          inContainer:(DEPatchContainer *)container
                                  run:(DEMCPEditRun *)run
{
  DEMCPEditResult<NSArray<NSNumber *> *> *const layersResult =
    [DEMCPLayerPlacement layersForReferences:operation[@"ids"] inContainer:container run:run];
  NSArray<NSNumber *> *const layers = layersResult.value;
  if (!layers) {
    return [@"ungroupLayers `ids` " stringByAppendingString:layersResult.errorMessage ?: @""];
  }
  // What the menu checks before it enables Ungroup.
  for (NSNumber *identifier in layers) {
    DEPatchInstance *const layer = [container findPatchWithIdentifier:identifier.deIdentifierValue];
    DELayer *const entry = [container.layerHierarchy find:identifier.deIdentifierValue];
    NSString *const name = layer.name ?: layer.prototype ?: @"that layer";
    if (!layer.isReusableComponentContainer) {
      return [NSString stringWithFormat:@"%@ is not a group or a component that holds layers.", name];
    }
    if (entry.maskedLayers.count > 0) {
      return [NSString stringWithFormat:@"%@ masks layers: unmask it first.", name];
    }
    if (entry.sublayers.count == 0) {
      return [NSString stringWithFormat:@"%@ has no layers in it.", name];
    }
  }
  DERendererInspector *const canvasInspector = DEMCPCanvasInspector(@"ungroupLayers", layers, container, run);
  DEModelController *const modelController = run.modelController;
  DEInsertionModel *const insertionModel =
    [[run insertionModelForContainer:container] modelByUngroupingLayers:layers
                                                                inPatch:container
                                                      rendererInspector:canvasInspector
                                                      bindingDataSource:modelController.bindingDataSource
                                                      portValuesManager:modelController.portValuesManager
                                                             mainLookup:modelController.mainLookup];
  return insertionModel ? [run insert:[insertionModel insertionModelWithFocus:nil]]
                        : @"Origami could not ungroup those layers.";
}

@end

NS_ASSUME_NONNULL_END
