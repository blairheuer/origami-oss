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

#import "DEModelController+LayerMeasurement.h"

#import <DEReportObjC/DEReportObjC.h>
#import <EditorLib/DERendererInspector.h>
#import <EditorLib/DERendererInspector+Utils.h>
#import <EngineBridge/DEEngineBridge.h>
#import <Model/DECanvasStateModel.h>
#import <Model/DEComposition.h>
#import <Model/DELayer.h>
#import <Model/DELayerHierarchy.h>
#import <Model/DEPatchModel.h>
#import <Model/NSNumber+DEIdentifier.h>
#import <Renderer/DRRenderStateInspector.h>
#import <Utils/NSArray+DAdditions.h>
#import <diamond/foundation/RenderStateInspector.h>

NS_ASSUME_NONNULL_BEGIN

// Long enough for one frame of a large document, short enough that a stuck engine does not hang the editor.
static const NSTimeInterval kDELayerMeasurementTimeout = 2.0;

@implementation DEModelController (LayerMeasurement)

- (nullable DERendererInspector *)rendererInspector:(nullable DERendererInspector *)inspector
                                    measuringLayers:(NSArray<NSNumber *> *)layers
                                        inContainer:(DEPatchContainer *)container
{
  DEReportMustFixIfNotMainThread();
  DEComposition *const composition = self.composition;
  NSArray<NSNumber *> *const layerIDs = [layers filter:^BOOL(NSNumber *identifier) {
    return [container.layerHierarchy find:identifier.deIdentifierValue] != nil;
  }];
  DEComponent *const component = [composition.documentComponents.allObjects
    de_firstObjectPassingTest:^BOOL(DEComponent *candidate, NSUInteger idx, BOOL *stop) {
      return candidate.identifier == container.identifier;
    }];
  if (layerIDs.count == 0 || (!component && container.identifier != composition.root.identifier)) {
    return inspector;
  }
  const BOOL inspectorHasLaidThemOut =
    inspector && ![layerIDs de_firstObjectPassingTest:^BOOL(NSNumber *identifier, NSUInteger idx, BOOL *stop) {
      return ![inspector findRenderLayerMustCheckIfValid:identifier.deIdentifierValue loopIndex:0].isValid();
    }];
  if (inspectorHasLaidThemOut) {
    return inspector;
  }

  // The layers and every layer holding them, any of which may be disabled.
  DELayerHierarchy *const hierarchy = container.layerHierarchy;
  NSMutableSet<NSNumber *> *const forceEnabled = [NSMutableSet setWithArray:layerIDs];
  for (NSNumber *identifier in layerIDs) {
    [forceEnabled addObjectsFromArray:[hierarchy allParentsIdsOfLayer:identifier.deIdentifierValue]];
  }
  [forceEnabled removeObject:@(hierarchy.root.identifier)];
  // In the root, the Screen holding them (grouped layers share a parent) renders as an artboard, as on the canvas.
  DECanvasStateModel *const screen = component
    ? nil
    : [composition.canvasStates de_firstObjectPassingTest:^BOOL(DECanvasStateModel *state, NSUInteger idx, BOOL *stop) {
        return state.isScreen && [forceEnabled containsObject:@(state.patchID)];
      }];
  const std::shared_ptr<diamond::engine::RenderState> renderState =
    [self.engineBridge renderStateLayingOutOnce:component ? component.identifier : DEIdentifierInvalid
                                       artboard:screen ? screen.patchID : DEIdentifierInvalid
                            forceEnablingLayers:forceEnabled
                                        timeout:kDELayerMeasurementTimeout];
  if (!renderState) {
    return inspector;
  }
  // Rooted as the canvas roots the artboard: a Screen's content, or a component's top layer.
  const DEIdentifier rootRendererIdentifier = screen ? screen.renderRootIdentifier
    : component                                      ? hierarchy.root.sublayers.lastObject.identifier
                                                     : DEIdentifierInvalid;
  DRRenderStateInspector *const renderStateInspector = [[DRRenderStateInspector alloc]
    initWithRenderStateInspector:std::make_shared<diamond::engine::RenderStateInspector>(renderState)];
  return [DERendererInspector newWithInspector:renderStateInspector
                        rootRendererIdentifier:rootRendererIdentifier
                                  canvasStates:composition.canvasStates];
}

@end

NS_ASSUME_NONNULL_END
