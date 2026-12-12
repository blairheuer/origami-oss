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

#include "LottiePatch.h"

#include <PreferencesEngine/Preferences.h>
#include <diamond/foundation/LoopUtils.h>
#include <diamond/foundation/LottieResource.h>
#include <diamond/foundation/editor_data.h>
#include <diamond/foundation/layer_defaults.h>
#include <diamond/foundation/timed_asset_info.h>
#include "../util/layer_port_creation.h"
#include "PatchState.h"

namespace diamond::engine {
struct LottieVectorInfo {
  FloatVec2 naturalSize;
  Float animationDuration;

  LottieVectorInfo() : naturalSize({0, 0}), animationDuration(0.) {};

  LottieVectorInfo(const std::shared_ptr<const LottieResource> resource) {
    naturalSize = {resource->width(), resource->height()};
    animationDuration = resource->duration();
  }

  bool isValid() const {
    return (naturalSize.x > 0 && naturalSize.y > 0);
  }

  Float duration() const {
    return animationDuration;
  }
};

void LottiePatch::evaluate(IPatchEvaluationContext& ctx) const {
  const LoopCount inputLoopCount = ctx.loopCount();
  const Loop& inputLoopLottieFile = ctx.readLoop(LayerPorts::LottieAnimation);

  Loop outputLoopDuration = ctx.copyOutputLoop(Ports::Duration, inputLoopCount);
  Loop outputLoopCurrentTime =
      ctx.copyOutputLoop(Ports::CurrentTime, inputLoopCount);
  Loop outputLoopNaturalSize =
      ctx.copyOutputLoop(Ports::NaturalSize, inputLoopCount);

  bool needsScheduleOnRunLoopNextFrame = false;
  for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
    // We have lottie data if there is any duration.
    bool hasLottieData = static_cast<Float>(valueAtLoopIndex(
                             outputLoopDuration, loopIndex)) > 0.;

    // Update duration/naturalSize when the vector data changes.
    if (ctx.isDirtyAtLoopIndex(LayerPorts::LottieAnimation, loopIndex)) {
      Float duration = (Float)LayerDefaults::UNKNOWN_TIME;
      FloatVec2 naturalSize = (FloatVec2)LayerDefaults::UNKNOWN_SIZE;

      // We only need to inspect file information when file has changed
      // Otherwise we can use the stored one.
      const ID resourceID = valueAtLoopIndex(inputLoopLottieFile, loopIndex);
      const auto& resource = ctx.getResource(resourceID);
      if (resourceIsLottieFile(resource)) {
        const LottieVectorInfo lottieAnimationInfo =
            LottieVectorInfo(resourceAsLottie(resource));
        if (lottieAnimationInfo.isValid()) {
          duration = lottieAnimationInfo.duration();
          naturalSize = lottieAnimationInfo.naturalSize;
          hasLottieData = true;
        }
      }

      outputLoopDuration[loopIndex] = duration;
      outputLoopNaturalSize[loopIndex] = naturalSize;
    }

    // Determine current time from timed asset, if we have Lottie data.
    Float currentTime = (Float)LayerDefaults::UNKNOWN_TIME;
    if (hasLottieData) {
      const auto timedAsset =
          ctx.timedAsset(ctx.patchIndexPathAtLoopIndex(loopIndex));
      if (timedAsset.has_value()) {
        const auto& info = timedAsset.value();
        if (info.currentTime.has_value()) {
          currentTime = *info.currentTime;
        }
      }
    }
    outputLoopCurrentTime[loopIndex] = currentTime;

    if (hasLottieData) {
      needsScheduleOnRunLoopNextFrame = true;
    }
  }

  ctx.writeLoop(Ports::Duration, std::move(outputLoopDuration));
  ctx.writeLoop(Ports::CurrentTime, std::move(outputLoopCurrentTime));
  ctx.writeLoop(Ports::NaturalSize, std::move(outputLoopNaturalSize));

  // Keep scheduled as long as we have keyframes data to update current time.
  if (needsScheduleOnRunLoopNextFrame) {
    ctx.scheduleOnRunLoopNextFrame();
  }
}

static Port makeLottieAnimationPort() {
  return Port{
      .name = "Lottie Animation",
      .tag = LayerPorts::LottieAnimation,
      .typeInfo = {Type::LOTTIE_ANIMATION},
      .defaultValue = LayerDefaults::UNKNOWN_LOTTIE,
  };
}

std::vector<Patch> LottiePatch::prototypePatches(void) const {
  // NOTE: When removing enableZIndexPort, move this back into the inline
  // declaration. Had to move it outside for compilation.
  Array<Port> inputs;
  if (diamond::engine::preferences::enableZIndexPort()) {
    inputs = {
        // Main: HF
        makeEnablePort(),
        makePositionPort(),
        makePositionTypePort(),
        makeZIndexPort(),
        makeSizePort(),
        makeAnchorPort(),
        // Main : Component
        makeLottieAnimationPort(),
        makeVideoContentModePort(),
        // Main: LF
        makeOpacityPort(),
        // Category: Video
        makeLayerPortForTag(
            LayerPorts::Play,
            LayerDefaults::PLAY,
            PortEditorData{
                .category = LayerDefaults::Categories::PLAYBACK,
            }),
        makeVideoSpeedPort(),
        makeVideoLoopPort(),
        makeVideoScrubPort(),
        makeVideoScrubTimePort(),
        CATEGORY_LAYOUT_CHILD CATEGORY_TRANSFORM makeBlendModePort()};
  } else {
    inputs = {
        // Main: HF
        makeEnablePort(),
        makePositionPort(),
        makePositionTypePort(),
        makeSizePort(),
        makeAnchorPort(),
        // Main : Component
        makeLottieAnimationPort(),
        makeVideoContentModePort(),
        // Main: LF
        makeOpacityPort(),
        // Category: Video
        makeLayerPortForTag(
            LayerPorts::Play,
            LayerDefaults::PLAY,
            PortEditorData{
                .category = LayerDefaults::Categories::PLAYBACK,
            }),
        makeVideoSpeedPort(),
        makeVideoLoopPort(),
        makeVideoScrubPort(),
        makeVideoScrubTimePort(),
        CATEGORY_LAYOUT_CHILD CATEGORY_TRANSFORM makeBlendModePort()};
  }
  return {Patch{
      .builtin = Builtin::LOTTIE_LAYER,
      .name = "Lottie Animation",
      .inputs = std::move(inputs),
      .outputs =
          {
              makeVideoCurrentTimeOutputPort(),
              makeVideoDurationOutputPort(),
              makeVideoNaturalSizeOutputPort(),
          },
      .editorData =
          PatchEditorData{
              .libraryInfo =
                  {
                      .tags =
                          {
                              kEditorDataLibraryInfoTagMediaLayer,
                          },
                      .category = kEditorDataLibraryInfoCategoryMedia,
                  },
          },
  }};
}
} // namespace diamond::engine
