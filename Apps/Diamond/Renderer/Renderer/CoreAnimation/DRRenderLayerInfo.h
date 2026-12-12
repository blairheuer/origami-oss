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

#import <Foundation/Foundation.h>

#import <Utils/DDefines.h>
#import <diamond/foundation/render_layer.h>

// Wraps basic renderLayer information in an NSObject so that it can be stored with the CALayer
// for easy reading later when querying the renderer.

D_FINAL_CLASS
@interface DRRenderLayerInfo : NSObject

- (void)updateWithRenderLayer:(const diamond::engine::RenderLayer &)renderLayer;

@property (nonatomic, readonly, assign) diamond::engine::FloatVec2 anchorPoint;
@property (nonatomic, readonly, assign) diamond::engine::FloatVec3 pivotPoint;
@property (nonatomic, readonly, assign) diamond::engine::FloatVec3 position;
@property (nonatomic, readonly, assign) diamond::engine::FloatVec3 rotation;
@property (nonatomic, readonly, assign) diamond::engine::FloatVec3 scale;
@property (nonatomic, readonly, assign) BOOL enabled;
@property (nonatomic, readonly, assign) BOOL isOcclusionCulled;
@end
