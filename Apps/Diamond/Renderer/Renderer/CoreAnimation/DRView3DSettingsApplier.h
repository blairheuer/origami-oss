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

#import <RendererBase/DRMediaManager.h>
#import <diamond/foundation/render_layer.h>

@class DRView3DLayer;

NS_ASSUME_NONNULL_BEGIN

// Shared by the CoreAnimation and ViewBased renderer paths so a 3D Scene
// layer's settings are only ever translated into layer properties once.
// Returns YES if a resource is still pending, meaning the caller should keep
// the layer scheduled for reconfiguration on a later frame.
BOOL DRApplyView3DSettingsToLayer(DRView3DLayer *view3DLayer,
                                  const diamond::engine::RenderLayer &renderLayer,
                                  id<DRMediaManager> mediaManager,
                                  CGFloat screenScale);

NS_ASSUME_NONNULL_END
