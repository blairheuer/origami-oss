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

#import "DESemaphoreWriterState.h"

#import <DEDevice/DEDeviceInfo.h>
#import <EditorLib/DECanvasController.h>
#import <EditorLib/DERendererInspector+Utils.h>
#import <EditorLib/DESemaphoreConstants.h>
#import <Model/DECanvasStateModel.h>
#import <Model/DECommonPorts.h>
#import <Model/DEComposition.h>
#import <Model/DEPatchEditorData.h>
#import <Model/DEPatchModel+Search.h>
#import <Utils/NSArray+DAdditions.h>

@interface DESemaphoreWriterState ()
@property (nonatomic, readwrite, strong) NSMutableArray<NSNumber *> *imageIdentifiers;
@end

@implementation DESemaphoreWriterState {
  NSMutableArray<NSNumber *> *_imageIdentifiers;
  NSDictionary<NSNumber *, NSValue *> *_canvasStatePositions;
}

+ (instancetype)initialStateWithComposition:(DEComposition *)composition
                               canvasStates:(NSArray<DECanvasStateModel *> *)canvasStates
                       canvasStatePositions:(NSDictionary<NSNumber *, NSValue *> *)canvasStatePositions
                                 portValues:(NSDictionary<NSNumber *, DEValue *> *)portValues
                           canvasController:(DECanvasController *)canvasController
                                     device:(DEDeviceInfo *)device
{
  return [[self.class alloc] initWithComposition:composition
                                     renderState:(RenderState) { }
                                     canvasState:nil
                                      portValues:portValues
                                imageIdentifiers:[NSMutableArray new]
                                          device:device
                                canvasController:canvasController
                               rendererInspector:nil // TODO: Do we need to be able to support non-canvas modes?
                                      parentSize:CGSizeZero
                                  inheritedScale:{1., 1.} // Defaults to 1 because inherited state is multiplied
                                 parentSemaphore:nil
                            canvasStatePositions:canvasStatePositions
                                     isRootState:YES
                                        inLayout:NO];
}

- (instancetype)rootStateWithRenderState:(diamond::engine::RenderState)renderState
                             canvasState:(DECanvasStateModel *)canvasState
{
  DERendererInspector *rendererInfo = [_canvasController rendererInfoForStateID:canvasState.stateID];

  return [[self.class alloc] initWithComposition:_composition
                                     renderState:renderState // overwritten
                                     canvasState:canvasState // overwritten
                                      portValues:_portValues
                                imageIdentifiers:_imageIdentifiers
                                          device:_device
                                canvasController:_canvasController
                               rendererInspector:rendererInfo
                                      parentSize:_parentSize
                                  inheritedScale:_inheritedScale
                                 parentSemaphore:_parentSemaphore
                            canvasStatePositions:_canvasStatePositions
                                     isRootState:_isRootState
                                        inLayout:_inLayout];
}

- (instancetype)childStateWithParentSize:(CGSize)parentSize
                             parentScale:(CGVector)parentScale
                         parentSemaphore:(NSDictionary *)parentSemaphore
{
  BOOL inLayout = [parentSemaphore[kDESemaphoreKeyLayout][kDESemaphoreKeyLayoutEnabled] boolValue];

  CGVector childScale = {
    .dx = _inheritedScale.dx * parentScale.dx,
    .dy = _inheritedScale.dy * parentScale.dy,
  };

  return [[self.class alloc] initWithComposition:_composition
                                     renderState:_renderState
                                     canvasState:_canvasState
                                      portValues:_portValues
                                imageIdentifiers:_imageIdentifiers
                                          device:_device
                                canvasController:_canvasController
                               rendererInspector:_rendererInspector
                                      parentSize:parentSize
                                  inheritedScale:childScale
                                 parentSemaphore:parentSemaphore
                            canvasStatePositions:_canvasStatePositions
                                     isRootState:NO
                                        inLayout:inLayout];
}

- (instancetype)initWithComposition:(DEComposition *)composition
                        renderState:(diamond::engine::RenderState)renderState
                        canvasState:(DECanvasStateModel *)canvasState
                         portValues:(NSDictionary<NSNumber *, DEValue *> *)portValues
                   imageIdentifiers:(NSMutableArray<NSNumber *> *)imageIdentifiers
                             device:(DEDeviceInfo *)device
                   canvasController:(DECanvasController *)canvasController
                  rendererInspector:(DERendererInspector *)rendererInspector
                         parentSize:(CGSize)parentSize
                     inheritedScale:(CGVector)inheritedScale
                    parentSemaphore:(NSDictionary *)parentSemaphore
               canvasStatePositions:(NSDictionary<NSNumber *, NSValue *> *)canvasStatePositions
                        isRootState:(BOOL)isRootState
                           inLayout:(BOOL)inLayout
{
  self = [super init];
  if (!self) {
    return nil;
  }

  self->_renderState = renderState;
  self->_canvasState = [canvasState copy];
  self->_composition = composition;
  self->_portValues = [portValues copy];
  self->_imageIdentifiers = imageIdentifiers; // Do not copy, accumulates in here.
  self->_device = device;
  self->_canvasController = canvasController;
  self->_rendererInspector = rendererInspector;
  self->_parentSize = parentSize;
  self->_inheritedScale = inheritedScale;
  self->_parentSemaphore = [parentSemaphore copy];
  self->_canvasStatePositions = canvasStatePositions;
  self->_isRootState = isRootState;
  self->_inLayout = inLayout;

  return self;
}

#pragma mark - Accumulators

- (NSInteger)imageIndexForImageIdentifier:(DEIdentifier)imageIdentifier
{
  // Note: Semaphore images are refererenced by index, so we want to return the same
  // index for any subsequent referneces to the same image.
  NSNumber *obj = @(imageIdentifier);
  NSInteger index = [_imageIdentifiers indexOfObject:obj];
  if (index == NSNotFound) {
    [_imageIdentifiers addObject:obj];
    index = _imageIdentifiers.count - 1;
  }
  return index;
}

#pragma mark - Helpers

- (DEPatchInstance *)patchForLayerHierarchy:(const RenderLayerHierarchy &)hierarchy
{
  const DEIdentifier patchID = hierarchy.layerPath.legacyPatchID();

  DEPatchInstance *patch = [_composition.root findPatchWithIdentifier:patchID];
  if (patch) {
    return patch;
  }

  for (DEComponent *const component in _composition.documentComponents) {
    patch = [component findPatchWithIdentifier:hierarchy.layerPath.legacyPatchID()];
    if (patch) {
      return patch;
    }
  }

  return nil;
}

- (std::optional<RenderLayer>)renderLayerForLayerHierarchy:(const RenderLayerHierarchy &)hierarchy
{
  // Returns an optional, so get RenderLayer and return only if valid.
  const auto &renderLayer = _renderState.getLayerMustCheckIfValid(hierarchy.layerPath);
  if (renderLayer.isValid()) {
    return renderLayer;
  }
  return std::nullopt;
}

- (CGPoint)frameOriginForCanvasState
{
  return _canvasStatePositions[@(self.canvasState.stateID)].pointValue;
}

- (CGSize)frameSizeForCanvasState
{
  CGSize screenSize = self.canvasState.resizableSize;
  if (CGSizeEqualToSize(screenSize, CGSizeZero)) {
    screenSize = _device.defaultInterfaceOrientationScreenSize;
  }
  return screenSize;
}

- (DECanvasStateModel *)canvasStateModelForScreen:(DEIdentifier)screenIdentifier
{
  return
    [_composition.canvasStates de_firstObjectPassingTest:^BOOL(DECanvasStateModel *state, NSUInteger idx, BOOL *stop) {
      return state.patchID == screenIdentifier;
    }];
}

- (RenderLayerHierarchy *)hierarchyForRenderRoot:(DEIdentifier)renderRootIdentifier
{
  return _renderState.getHierarchyForRenderRootID(renderRootIdentifier);
}

@end
