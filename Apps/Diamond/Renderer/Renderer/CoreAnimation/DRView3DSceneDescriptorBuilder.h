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
#import <diamond/foundation/render_state.h>

@class DRView3DNodeDescriptor;

NS_ASSUME_NONNULL_BEGIN

// Shared by the CoreAnimation and ViewBased renderer paths so a 3D Scene's
// child layers are only ever walked and translated into descriptors once.
NSArray<DRView3DNodeDescriptor *> *_Nullable DRView3DNodeDescriptorsForHierarchy(
  const diamond::engine::RenderLayerHierarchy &hierarchy,
  const diamond::engine::IRenderLayerGetter &renderState,
  id<DRMediaManager> mediaManager,
  BOOL *resourcePending);

NS_ASSUME_NONNULL_END
