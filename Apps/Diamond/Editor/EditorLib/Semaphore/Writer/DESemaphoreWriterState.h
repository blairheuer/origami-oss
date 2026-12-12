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

#import <optional>

#import <Model/DECanvasStateModel.h>
#import <Model/DEIdentifier.h>
#import <Utils/DDefines.h>
#import <diamond/foundation/render_state.h>

@class DECanvasController;
@class DECanvasStateModel;
@class DEComposition;
@class DEDeviceInfo;
@class DEPatchInstance;
@class DERendererInspector;
@class DEValue;

using diamond::engine::RenderLayer;
using diamond::engine::RenderState;
using diamond::engine::RenderLayerHierarchy;

NS_ASSUME_NONNULL_BEGIN

D_FINAL_CLASS
@interface DESemaphoreWriterState : NSObject

// State that is global which may be needed.
@property (nonatomic, readonly, strong) DEComposition *composition;
@property (nonatomic, readonly, strong) NSDictionary<NSNumber *, DEValue *> *portValues;
@property (nonatomic, readonly, strong) DECanvasController *canvasController;
@property (nonatomic, readonly, strong) DEDeviceInfo *device;

// State that can change.
@property (nonatomic, readonly, assign) BOOL isRootState;
@property (nonatomic, readonly, assign) RenderState renderState;
@property (nonatomic, readonly, copy) DECanvasStateModel *canvasState;
@property (nonatomic, readonly, assign) CGSize parentSize;
@property (nonatomic, readonly, assign) CGVector inheritedScale;
@property (nonatomic, readonly, strong) NSDictionary *parentSemaphore;
@property (nonatomic, readonly, strong) DERendererInspector *rendererInspector;

// State that is computed.
@property (nonatomic, readonly, assign) BOOL inLayout;

// Accumulators
@property (nonatomic, readonly, strong) NSArray<NSNumber *> *imageIdentifiers;

// Registers the image identifier, allocating an index if new and returning the same one
// on subsequent calls.
- (NSInteger)imageIndexForImageIdentifier:(DEIdentifier)imageIdentifier;

// Helpers
- (DEPatchInstance *)patchForLayerHierarchy:(const RenderLayerHierarchy &)hierarchy;
- (std::optional<RenderLayer>)renderLayerForLayerHierarchy:(const RenderLayerHierarchy &)hierarchy;

- (CGPoint)frameOriginForCanvasState;
- (CGSize)frameSizeForCanvasState;
- (DECanvasStateModel *)canvasStateModelForScreen:(DEIdentifier)screenIdentifier;
- (RenderLayerHierarchy *)hierarchyForRenderRoot:(DEIdentifier)renderRootIdentifier;

D_INIT_AND_NEW_UNAVAILABLE

// Initial state when starting to process semaphore.
+ (instancetype)initialStateWithComposition:(DEComposition *)composition
                               canvasStates:(NSArray<DECanvasStateModel *> *)canvasStates
                       canvasStatePositions:(NSDictionary<NSNumber *, NSValue *> *)canvasStatePositions
                                 portValues:(NSDictionary<NSNumber *, DEValue *> *)portValues
                           canvasController:(DECanvasController *)canvasController
                                     device:(DEDeviceInfo *)device;

// Root state for layers at the top of the export process.
- (instancetype)rootStateWithRenderState:(RenderState)renderState canvasState:(DECanvasStateModel *)canvasState;

// Child state for layers within other layers.
- (instancetype)childStateWithParentSize:(CGSize)parentSize
                             parentScale:(CGVector)parentScale
                         parentSemaphore:(NSDictionary *)parentSemaphore;

@end

NS_ASSUME_NONNULL_END
