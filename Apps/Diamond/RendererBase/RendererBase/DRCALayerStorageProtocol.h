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

#import <QuartzCore/QuartzCore.h>

#import <RendererBase/DRIdentifier.h>
#import <diamond/foundation/PatchIndexPath.h>
#import <diamond/foundation/render_layer.h>

struct DRCALayerReuseKey;

#define SYNTHESIZE_LAYER_STORAGE_PROTOCOL()                                                                            \
  @synthesize dr_patchIndexPath;                                                                                       \
  @synthesize dr_lastChangeFrameNumber;                                                                                \
  @synthesize dr_reuseKey;                                                                                             \
  @synthesize dr_propertyState;                                                                                        \
  @synthesize dr_isRootLayer;                                                                                          \
  @synthesize dr_borderLayer;                                                                                          \
  @synthesize dr_borderIsDirectlyOnLayer;                                                                              \
  @synthesize dr_renderLayerInfo;                                                                                      \
  @synthesize dr_shapePathKey;                                                                                         \
  @synthesize dr_configurationCacheKey;                                                                                \
  @synthesize dr_cornerRadiusMaskLayer;

@class DRCAConfigurationCacheKey;
@class DRCALayerPropertyState;
@class DRCAShapeLayer;
@class DRRenderLayerInfo;
@class DRShapePathKey;

@protocol DRCALayerStorageProtocol <NSObject>

@property (nonatomic, assign) diamond::engine::PatchIndexPath dr_patchIndexPath;

@property (nonatomic, assign) diamond::engine::FrameNumber dr_lastChangeFrameNumber;

@property (nonatomic, assign) std::optional<DRCALayerReuseKey> dr_reuseKey;

@property (nonatomic, strong) DRCALayerPropertyState *dr_propertyState;

@property (nonatomic, assign) BOOL dr_isRootLayer;

@property (nonatomic, strong) DRCAShapeLayer *dr_borderLayer;

@property (nonatomic, assign) BOOL dr_borderIsDirectlyOnLayer;

@property (nonatomic, strong) DRRenderLayerInfo *dr_renderLayerInfo;

@property (nonatomic, strong) DRShapePathKey *dr_shapePathKey;

@property (nonatomic, strong) DRCAConfigurationCacheKey *dr_configurationCacheKey;

@property (nonatomic, strong) DRCAShapeLayer *dr_cornerRadiusMaskLayer;

@end
