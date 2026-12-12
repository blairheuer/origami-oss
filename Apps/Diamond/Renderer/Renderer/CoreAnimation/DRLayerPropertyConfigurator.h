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

#import <QuartzCore/QuartzCore.h>

#import <RendererBase/DRCALayerStorageProtocol.h>
#import <RendererBase/DRMediaManager.h>
#import <diamond/foundation/render_layer.h>

#import "DRCARenderLayerHostPlan.h"

NS_ASSUME_NONNULL_BEGIN

typedef void (^DRResourceRequestBlock)(diamond::engine::ID resourceId);
typedef void (^DRResourceReadyBlock)(void);

void updateRenderLayerInfo(CALayer<DRCALayerStorageProtocol> *layer, const diamond::engine::RenderLayer &renderLayer);

void configureDefaultLayerPropertiesForLayer(CALayer<DRCALayerStorageProtocol> *layer,
                                             const CGSize &size,
                                             const diamond::engine::RenderLayer &renderLayer,
                                             BOOL matchesEditingTextLayerIdentifier,
                                             BOOL shouldRasterize,
                                             CGFloat screenScale,
                                             const CGSize &screenSize);

// Builds the shape descriptor (geometry + pivot + transform) for one Reflective
// Element child, consumed by DRReflectiveContainerLayer.childShapes to drive the
// merged glass silhouette. Shared by both renderers so their child-gathering stays
// in sync. Keys (NSNumber unless noted): x/y (top-left, points), w/h (size),
// corner (radius), px/py (pivot, 0-1); optional transform (NSValue<CATransform3D>),
// present only when the element has an in-plane (2D) rotation/scale. The transform
// is restricted to the 2D subset the flat SDF can represent (Z rotation, X/Y scale).
NSDictionary<NSString *, id> *reflectiveElementShapeForChild(const diamond::engine::RenderLayer &child);

void clearBorder(CALayer<DRCALayerStorageProtocol> *layer);

void applyBorderToLayer(CALayer<DRCALayerStorageProtocol> *layer,
                        const diamond::engine::RenderLayer &renderLayer,
                        const DRCARenderLayerHostPlan &hostPlan);

void applyBlendModeToLayer(CALayer<DRCALayerStorageProtocol> *layer, const diamond::engine::RenderLayer &renderLayer);

void clearBlendMode(CALayer<DRCALayerStorageProtocol> *layer);

void applyEffectsToLayerContents(CALayer<DRCALayerStorageProtocol> *layer,
                                 const diamond::engine::RenderLayer &renderLayer,
                                 id<DRMediaManager> _Nullable mediaManager,
                                 DRResourceRequestBlock _Nullable resourceRequestBlock,
                                 DRResourceReadyBlock _Nullable resourceReadyBlock);

void clearContentLayerEffects(CALayer<DRCALayerStorageProtocol> *layer);

void clearShadow(CALayer<DRCALayerStorageProtocol> *layer);

void applyShadowToLayer(CALayer<DRCALayerStorageProtocol> *layer,
                        BOOL hasChildren,
                        const diamond::engine::RenderLayer &renderLayer);

NS_ASSUME_NONNULL_END
