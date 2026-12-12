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

#import <CoreGraphics/CoreGraphics.h>
#import <Foundation/Foundation.h>

#import <RendererBase/DRCALayerStorageProtocol.h>
#import <RendererBase/DRDefines.h>
#import <Utils/DDefines.h>
#import <diamond/foundation/render_layer.h>

NS_ASSUME_NONNULL_BEGIN

D_FINAL_CLASS
@interface DRCALayerShapeGeometry : NSObject

D_INIT_AND_NEW_UNAVAILABLE

+ (CGFloat)constrainedCornerRadiusForLayer:(CALayer<DRCALayerStorageProtocol> *)layer
                               renderLayer:(const diamond::engine::RenderLayer &)renderLayer;

+ (NSUInteger)maskedCornerRadiusForCornerRadius:(const diamond::engine::FloatVec4 &)cornerRadius;

+ (CGPathRef _Nullable)updatedPathForLayer:(CALayer<DRCALayerStorageProtocol> *)layer
                               renderLayer:(const diamond::engine::RenderLayer &)renderLayer
                                      rect:(const CGRect &)rect
                                    radius:(const diamond::engine::FloatVec4 &)radius
                                adjustment:(CGFloat)adjustment
                             minimumRadius:(CGFloat)minimumRadius CF_RETURNS_RETAINED;

+ (void)clearCornerRadiusMaskLayerForLayer:(CALayer<DRCALayerStorageProtocol> *)layer;

@end

NS_ASSUME_NONNULL_END
