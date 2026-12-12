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

#import "DRView3DSceneDescriptorBuilder.h"

#import "DRView3DLayer.h"

using diamond::engine::RenderLayerType;

NSArray<DRView3DNodeDescriptor *> *_Nullable DRView3DNodeDescriptorsForHierarchy(
  const diamond::engine::RenderLayerHierarchy &hierarchy,
  const diamond::engine::IRenderLayerGetter &renderState,
  id<DRMediaManager> mediaManager,
  BOOL *resourcePending)
{
  NSMutableArray<DRView3DNodeDescriptor *> *descriptors = nil;

  for (const auto &childHierarchy : hierarchy.sublayers) {
    const auto &childLayer = renderState.getLayerMustCheckIfValid(childHierarchy.layerPath);
    if (!childLayer.isValid() ||
        (childLayer.type != RenderLayerType::MODEL_3D && childLayer.type != RenderLayerType::GROUP_3D)) {
      continue;
    }

    if (descriptors == nil) {
      descriptors = [NSMutableArray array];
    }

    if (!childLayer.enable) {
      continue;
    }

    if (childLayer.type == RenderLayerType::GROUP_3D) {
      NSArray<DRView3DNodeDescriptor *> *const childDescriptors =
        DRView3DNodeDescriptorsForHierarchy(childHierarchy, renderState, mediaManager, resourcePending);
      DRView3DNodeDescriptor *const descriptor =
        [[DRView3DNodeDescriptor alloc] initWithPosition:childLayer.position
                                                rotation:childLayer.rotation
                                                   scale:childLayer.scale
                                                 opacity:childLayer.opacity
                                                   setup:childLayer.setup3D
                                        childDescriptors:childDescriptors ?: @[]];
      [descriptors addObject:descriptor];
      continue;
    }

    NSURL *modelURL = nil;
    const diamond::engine::ID modelId = childLayer.contents;
    if (modelId != diamond::engine::IDInvalid) {
      modelURL = [mediaManager model3DURLWithId:modelId];
      if (modelURL == nil) {
        [mediaManager requireResource:modelId];
        *resourcePending = YES;
      }
    }

    const diamond::engine::Model3DPlaybackSettings playbackSettings =
      childLayer.model3DPlayback.value_or(diamond::engine::Model3DPlaybackSettings {});
    NSArray<DRView3DNodeDescriptor *> *const childDescriptors =
      DRView3DNodeDescriptorsForHierarchy(childHierarchy, renderState, mediaManager, resourcePending) ?: @[];
    DRView3DModelDescriptor *const descriptor =
      [[DRView3DModelDescriptor alloc] initWithModelURL:modelURL
                                               position:childLayer.position
                                               rotation:childLayer.rotation
                                                  scale:childLayer.scale
                                            setupOffset:childLayer.model3DOrigin
                                          setupRotation:childLayer.model3DOriginRotation
                                             setupScale:childLayer.model3DOriginScale
                                       setupOrientation:childLayer.model3DOriginOrientation
                                         animationIndex:playbackSettings.animationIndex
                                                playing:playbackSettings.playing
                                                looping:playbackSettings.loop
                                              scrubbing:playbackSettings.scrubbing
                                              scrubTime:playbackSettings.scrubTime
                                                   rate:playbackSettings.rate
                                                opacity:childLayer.opacity
                                                  setup:childLayer.setup3D
                                       childDescriptors:childDescriptors];
    [descriptors addObject:descriptor];
  }

  return [descriptors copy];
}
