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

#import <diamond/foundation/render_layer.h>

@class DEModelController;

NS_ASSUME_NONNULL_BEGIN

/// The render_tree name of a layer type: the engine's name in lower camel case without `PRIVATE_` (`text`, `colorFill`,
/// `reflectiveContainer`, …).
NSString *DEMCPRenderLayerTypeName(diamond::engine::RenderLayerType type);

/**
 Every property of a render layer that differs from a new RenderLayer's, by its RenderLayer name and as the engine holds
 it (positions relative to the parent, sizes in points, already laid out). Vectors use the inspector's labels, colors and
 paths the read format, resources `{ "resource": … }`, layer references a location as in logs, settings groups (text,
 stroke, shadow, video, particles, …) and unstructured values (reflective props, shader uniforms, map annotations) in full.
 Leaves out the layer's own path, its parent and the type, which the tree carries.
 */
NSDictionary<NSString *, id> *DEMCPRenderLayerProperties(const diamond::engine::RenderLayer &layer,
                                                         DEModelController *modelController);

NS_ASSUME_NONNULL_END
