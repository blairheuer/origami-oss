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

#import "DRView3DSettingsApplier.h"

#import <RendererBase/DRImageResponse.h>

#import "DRView3DLayer.h"

using diamond::engine::ID;
using diamond::engine::IDInvalid;
using diamond::media::ImageRequestStatus;

BOOL DRApplyView3DSettingsToLayer(DRView3DLayer *view3DLayer,
                                  const diamond::engine::RenderLayer &renderLayer,
                                  id<DRMediaManager> mediaManager,
                                  CGFloat screenScale)
{
  BOOL resourcePending = NO;

  if (renderLayer.view3D.has_value()) {
    const diamond::engine::View3DSettings &view3DSettings = *renderLayer.view3D;

    const ID imageBasedLightingId = view3DSettings.imageBasedLightingId;
    if (imageBasedLightingId != IDInvalid) {
      const folly::not_null_unique_ptr<diamond::renderer::DRImageResponse> imageResponse =
        [mediaManager imageWithId:imageBasedLightingId forSize:CGSizeZero withScale:screenScale];
      if (imageResponse->status() == ImageRequestStatus::Ready) {
        view3DLayer.imageBasedLightingImage = imageResponse->image();
      } else {
        [mediaManager requireResource:imageBasedLightingId];
        view3DLayer.imageBasedLightingImage = nil;
        resourcePending = YES;
      }
    } else {
      view3DLayer.imageBasedLightingImage = nil;
    }
    view3DLayer.imageBasedLightingEnabled = view3DSettings.imageBasedLightingEnabled;
    view3DLayer.imageBasedLightingIntensity = view3DSettings.imageBasedLightingIntensity;
    view3DLayer.showImageBasedLightingBackground = view3DSettings.showImageBasedLightingBackground;

    view3DLayer.fieldOfView = view3DSettings.fieldOfView;
    view3DLayer.cameraNear = view3DSettings.cameraNear;
    view3DLayer.cameraFar = view3DSettings.cameraFar;
    view3DLayer.cameraProjectionType = view3DSettings.cameraProjectionType;
    view3DLayer.cameraPosition = view3DSettings.cameraPosition;
    view3DLayer.cameraRotation = view3DSettings.cameraRotation;
  }

  return resourcePending;
}
