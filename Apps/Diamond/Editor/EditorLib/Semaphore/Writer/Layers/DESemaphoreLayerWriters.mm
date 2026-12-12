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

#import "DESemaphoreLayerWriters.h"

#import <DEReportObjC/DEReportObjC.h>
#import <EditorLib/DESemaphoreArtboardLayerWriter.h>
#import <EditorLib/DESemaphoreColorFillLayerWriter.h>
#import <EditorLib/DESemaphoreEllipseLayerWriter.h>
#import <EditorLib/DESemaphoreGradientFillLayerWriter.h>
#import <EditorLib/DESemaphoreGroupLayerWriter.h>
#import <EditorLib/DESemaphoreImageLayerWriter.h>
#import <EditorLib/DESemaphoreLayerWriter+Private.h>
#import <EditorLib/DESemaphoreRectangleLayerWriter.h>
#import <EditorLib/DESemaphoreShapeLayerWriter.h>
#import <EditorLib/DESemaphoreTextLayerWriter.h>
#import <EditorModel/DESemaphoreWriterPatchSelection+Utils.h>
#import <Model/DECanvasStateModel.h>
#import <Model/DECommonPatches.h>
#import <Model/DEComposition.h>
#import <Model/DEPatchEditorData.h>
#import <Model/DEPatchModel.h>
#import <Model/DEPatchModel+Classifications.h>
#import <Model/DEPatchModel+Search.h>
#import <diamond/foundation/render_layer.h>

@interface DESemaphoreLayerWriters ()
@property (class, nonatomic, readonly, strong) NSArray<Class> *layerWriterClasses;
@property (class, nonatomic, readonly, strong) NSDictionary<NSString *, Class> *layerPrototypeToLayerWriterClassMap;
@end

@implementation DESemaphoreLayerWriters

+ (NSArray<Class> *)layerWriterClasses
{
  static NSArray<Class> *classes = nil;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    classes = @[

      // NOTE: Add all layer writer classes here so that they can be considered when
      // mapping layers to writers.

      [DESemaphoreArtboardLayerWriter class],
      [DESemaphoreColorFillLayerWriter class],
      [DESemaphoreEllipseLayerWriter class],
      [DESemaphoreGradientFillLayerWriter class],
      [DESemaphoreGroupLayerWriter class],
      [DESemaphoreImageLayerWriter class],
      [DESemaphoreRectangleLayerWriter class],
      [DESemaphoreShapeLayerWriter class],
      [DESemaphoreTextLayerWriter class],
    ];
  });
  return classes;
}

+ (NSDictionary<NSString *, Class> *)layerPrototypeToLayerWriterClassMap
{
  static NSDictionary<NSString *, Class> *map = nil;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    NSMutableDictionary<NSString *, Class> *mutableMap = [NSMutableDictionary new];
    [self.layerWriterClasses enumerateObjectsUsingBlock:^(Class klass, NSUInteger idx, BOOL *stop) {
      NSArray<NSString *> *prototypes = [klass performSelector:@selector(supportedPrototypes)];
      [prototypes enumerateObjectsUsingBlock:^(NSString *prototype, NSUInteger innerIdx, BOOL *innerStop) {
        mutableMap[prototype] = klass;
      }];
    }];
    map = [mutableMap copy];
  });
  return map;
}

+ (DESemaphoreLayerWriter *)layerWriterForLayerHierarchy:(const RenderLayerHierarchy &)hierarchy
                                                   state:(DESemaphoreWriterState *)state
{
  auto optionalRenderLayer = [state renderLayerForLayerHierarchy:hierarchy];
  if (!optionalRenderLayer.has_value()) {
    // TODO(blair): Is this sufficient or do we need to do something? Can this happen?
    return nil;
  }

  BOOL sourceIsArtboard = NO;
  DESemaphoreWriterPatchSelection *targetPatchSelection = nil;

  Class layerWriterClass = nil;
  if (hierarchy.layerPath.legacyPatchID() == DEIdentifierInvalid) {
    // Create an artboard for the root layer
    layerWriterClass = [DESemaphoreArtboardLayerWriter class];
    sourceIsArtboard = YES;
  } else if (state.canvasState.isComponent && state.isRootState) {
    // Write the root of components using the artboard writer
    layerWriterClass = [DESemaphoreArtboardLayerWriter class];

    if (DEPatchContainer *container = [state.composition findContainer:state.canvasState.patchID]) {
      targetPatchSelection = [DESemaphoreWriterPatchSelection patchContainerWithPatchContainer:container];
    }
  } else {
    // Grab the patch to know the prototype to figure out the best layer writer.

    DEPatchInstance *instance = [state patchForLayerHierarchy:hierarchy];
    if (instance) {
      targetPatchSelection = [DESemaphoreWriterPatchSelection patchInstanceWithPatchInstance:instance];
      sourceIsArtboard = instance.isArtboard;
      if (sourceIsArtboard) {
        layerWriterClass = [DESemaphoreArtboardLayerWriter class];
      } else {
        layerWriterClass = self.layerPrototypeToLayerWriterClassMap[instance.prototype];
      }
    }
  }

  // If we don't have a prototype for the patch, it could be a macro patch, so just assume
  // we want to use the group layer writer for this.
  if (!layerWriterClass) {
    layerWriterClass = [DESemaphoreGroupLayerWriter class];
  }

  RenderLayerHierarchy updatedHierarchy = hierarchy;
  DESemaphoreWriterPatchSelection *sourcePatchSelection = targetPatchSelection;

  // Special case artboards to get their contents properly based on the context.
  if (sourceIsArtboard && targetPatchSelection != nil) {
    if (state.isRootState) {
      // If this is a root artboard, then we want to grab the hierarchy specific to the artboard,
      // instead of what is showing for the artboard in the home state, so we can see the contents.
      DECanvasStateModel *canvasStateModel = [state canvasStateModelForScreen:targetPatchSelection.identifier];
      if (canvasStateModel) {
        auto childHierarchy = [state hierarchyForRenderRoot:canvasStateModel.renderRootIdentifier];
        if (childHierarchy != nullptr) {
          updatedHierarchy = *childHierarchy;
          DEPatchInstance *layerPatchInstance = [state patchForLayerHierarchy:updatedHierarchy];
          targetPatchSelection = layerPatchInstance
            ? [DESemaphoreWriterPatchSelection patchInstanceWithPatchInstance:layerPatchInstance]
            : nil;
          DEReportMustFixIfNil(
            targetPatchSelection, @"Patch with id:%llu not found", updatedHierarchy.layerPath.legacyPatchID());
        }
      }
    } else {
      // If this is not a root artboard, then we want to grab the hierarchy based on what is shown
      // in the home state, so we don't show it unless presented.
      for (const auto &sublayer : hierarchy.sublayers) {
        DEPatchInstance *subpatch = [state patchForLayerHierarchy:sublayer];
        if (subpatch && [subpatch.prototype isEqualToString:DEPatchPrototypeSublayerContainer]) {
          targetPatchSelection = [DESemaphoreWriterPatchSelection patchInstanceWithPatchInstance:subpatch];
          optionalRenderLayer = [state renderLayerForLayerHierarchy:sublayer];
          // Use the layer hierarchy from the sublayer container, but keep masked layers from outside.
          updatedHierarchy = sublayer;
          updatedHierarchy.maskedLayers = hierarchy.maskedLayers;
          break;
        }
      }
    }
  }

  if (!optionalRenderLayer.has_value()) {
    return nil;
  }

  return [[layerWriterClass alloc] initWithState:state
                            targetPatchSelection:targetPatchSelection
                            sourcePatchSelection:sourcePatchSelection
                                     renderLayer:*optionalRenderLayer
                                       hierarchy:updatedHierarchy];
}

@end
