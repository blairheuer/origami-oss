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
#import <QuartzCore/CAMetalLayer.h>

#import <RendererBase/DRCALayerReuseKey.h>
#import <RendererBase/DRCALayerStorageProtocol.h>
#import <Utils/DDefines.h>
#import <diamond/foundation/types.h>
#import <diamond/foundation/unstructured.h>

NS_ASSUME_NONNULL_BEGIN

D_FINAL_CLASS

/// A Metal-based layer that renders custom fragment shaders.
///
/// This layer receives Metal shader source code and uniform values,
/// compiling the shader at runtime and rendering it to a fullscreen quad.
/// If no shader is provided or compilation fails, the layer renders transparently.
@interface DRShaderLayer : CAMetalLayer <DRCALayerStorageProtocol>

/// The Metal shader source code for the fragment shader.
/// When this changes, the pipeline will be recompiled on the next layout pass.
/// Pass nil or an empty string to render a transparent layer.
@property (nullable, nonatomic, copy) NSString *shaderSource;

/// Uniform values to pass to the shader, stored as key-value pairs.
/// Keys are uniform names (strings), values are the uniform data.
/// Supported value types: Float, FloatVec2, FloatVec3, FloatVec4, Integer, etc.
@property (nonatomic, assign) diamond::engine::Unstructured uniforms;

/// The private child subtree that should be rendered into the built-in iImage1 texture.
/// These layers are semantic children of the shader layer but are not inserted as visible CA sublayers.
@property (nonatomic, copy) NSArray<CALayer<DRCALayerStorageProtocol> *> *shaderChildLayers;

/// Whether the authored SKSL source actually references the built-in iImage1 input.
/// When false, the renderer skips the offscreen child-texture capture entirely.
@property (nonatomic, assign) BOOL usesBuiltinImageInput;

/// The size of the layer for proper rendering calculations.
@property (nonatomic, assign) diamond::engine::FloatVec2 layerSize;

/// Requests that the built-in child texture be refreshed now and once more on the next turn.
/// The follow-up refresh catches child layers that complete CA display/layout work one transaction later.
- (void)requestChildTextureRefresh;

@end

NS_ASSUME_NONNULL_END
