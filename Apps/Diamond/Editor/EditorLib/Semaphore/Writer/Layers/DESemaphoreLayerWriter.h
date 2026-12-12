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

#import <Utils/DDefines.h>
#import <diamond/foundation/render_layer.h>

@class DESemaphoreWriterPatchSelection;
@class DESemaphoreWriterState;
using diamond::engine::RenderLayer;
using diamond::engine::RenderLayerHierarchy;

@interface DESemaphoreLayerWriter : NSObject

D_INIT_AND_NEW_UNAVAILABLE

- (instancetype)initWithState:(DESemaphoreWriterState *)state
         targetPatchSelection:(DESemaphoreWriterPatchSelection *)targetPatchSelection
         sourcePatchSelection:(DESemaphoreWriterPatchSelection *)sourcePatchSelection
                  renderLayer:(const RenderLayer &)renderLayer
                    hierarchy:(const RenderLayerHierarchy &)hierarchy NS_DESIGNATED_INITIALIZER;

- (NSDictionary *)semaphore;

// The hierarchy for this writer; note that it could be different than what was passed in,
// in the case of this having a sublayer container.
@property (nonatomic, readonly) const RenderLayerHierarchy *hierarchy;

// The computed size for the layer.
@property (nonatomic, readonly) CGSize layerComputedSize;

// The scale specified on the specific layer.
@property (nonatomic, readonly) CGVector layerSpecifiedScale;

// Whether the layer can contain other layers. Defaults to NO.
@property (nonatomic, readonly) BOOL canContainSublayers;

// Whether the layer should be included in the semaphore output. Use to filter unneeded layers.
@property (nonatomic, readonly) BOOL shouldIncludeSemaphore;

@property (nonatomic, readonly) const std::vector<RenderLayerHierarchy> &sublayers;
@property (nonatomic, readonly) const std::vector<RenderLayerHierarchy> &maskedLayers;

@end
