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

#include "KeyframesPatch.h"

#include <PreferencesEngine/Preferences.h>
#include <diamond/foundation/KeyframesResource.h>
#include <diamond/foundation/LoopUtils.h>
#include <diamond/foundation/layer_defaults.h>
#include <diamond/foundation/timed_asset_info.h>
#include "../util/layer_port_creation.h"
#include "PatchState.h"

namespace diamond::engine {
struct KeyframesVectorInfo {
  FloatVec2 naturalSize = {0, 0};
  Integer animationFrameCount = 0;
  Integer frameRate = 0;
  Float animationDuration;

  KeyframesVectorInfo() : naturalSize({0, 0}) {};

  KeyframesVectorInfo(const std::shared_ptr<const KeyframesResource> resource) {
    frameRate = 60;
    animationFrameCount = (Integer)((Float)frameRate * resource->duration());
    naturalSize = {resource->width(), resource->height()};
    animationDuration = resource->duration();
  }

  bool isValid() const {
    return !(
        frameRate <= 0 || animationFrameCount <= 0 || naturalSize.x <= 0 ||
        naturalSize.y <= 0);
  }

  Float duration() const {
    return animationDuration;
  }
};

static Port makeKeyframesFilePort() {
  return Port{
      .name = "File",
      .tag = LayerPorts::KeyframesFile,
      .typeInfo = {Type::KEYFRAMES},
      .defaultValue = LayerDefaults::UNKNOWN_KF2,
  };
}

std::vector<Patch> KeyframesPatch::prototypePatches() const {
  // NOTE: When removing enableZIndexPort, move this back into the inline
  // declaration. Had to move it outside for compilation.
  Array<Port> inputs;
  if (diamond::engine::preferences::enableZIndexPort()) {
    inputs = {
        // Main: HF
        makeEnablePort(),
        makePositionPort(),
        makeZIndexPort(),
        makeSizePort(),
        makeAnchorPort(),
        // Main : Component
        makeKeyframesFilePort(),
        makeVideoPlayPort(),
        makeVideoContentModePort(),
        // Main: LF
        makeOpacityPort(),
        // Category: Video
        makeVideoLoopPort(),
        makeVideoScrubPort(),
        makeVideoScrubTimePort(),
        CATEGORY_LAYOUT_CHILD CATEGORY_TRANSFORM CATEGORY_FILTERS};
  } else {
    inputs = {
        // Main: HF
        makeEnablePort(),
        makePositionPort(),
        makeSizePort(),
        makeAnchorPort(),
        // Main : Component
        makeKeyframesFilePort(),
        makeVideoPlayPort(),
        makeVideoContentModePort(),
        // Main: LF
        makeOpacityPort(),
        // Category: Video
        makeVideoLoopPort(),
        makeVideoScrubPort(),
        makeVideoScrubTimePort(),
        CATEGORY_LAYOUT_CHILD CATEGORY_TRANSFORM CATEGORY_FILTERS};
  }
  return {Patch{
      .builtin = Builtin::KEYFRAMES_LAYER,
      .name = "Keyframes",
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

void KeyframesPatch::evaluate(IPatchEvaluationContext& ctx) const {
  const LoopCount inputLoopCount = ctx.loopCount();
  const Loop& inputLoopKeyframesFile = ctx.readLoop(LayerPorts::KeyframesFile);

  Loop outputLoopDuration = ctx.copyOutputLoop(Ports::Duration, inputLoopCount);
  Loop outputLoopCurrentTime =
      ctx.copyOutputLoop(Ports::CurrentTime, inputLoopCount);
  Loop outputLoopNaturalSize =
      ctx.copyOutputLoop(Ports::NaturalSize, inputLoopCount);

  bool needsScheduleOnRunLoopNextFrame = false;
  for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
    // We have keyframes data if there is any duration.
    bool hasKeyframesData = static_cast<Float>(valueAtLoopIndex(
                                outputLoopDuration, loopIndex)) > 0.;

    // Update duration/naturalSize when the file changes.
    if (ctx.isDirtyAtLoopIndex(LayerPorts::KeyframesFile, loopIndex)) {
      Float duration = (Float)LayerDefaults::UNKNOWN_TIME;
      FloatVec2 naturalSize = (FloatVec2)LayerDefaults::UNKNOWN_SIZE;

      // We only need to inspect file information when file has changed
      // Otherwise we can use the stored one.
      const ID resourceID = valueAtLoopIndex(inputLoopKeyframesFile, loopIndex);
      const auto& resource = ctx.getResource(resourceID);
      if (resourceIsKeyframes(resource)) {
        const KeyframesVectorInfo keyframesInfo =
            KeyframesVectorInfo(resourceAsKeyframes(resource));
        if (keyframesInfo.isValid()) {
          duration = keyframesInfo.duration();
          naturalSize = keyframesInfo.naturalSize;
          hasKeyframesData = true;
        }
      }

      outputLoopDuration[loopIndex] = duration;
      outputLoopNaturalSize[loopIndex] = naturalSize;
    }

    // Determine current time from timed asset, if we have keyframes data.
    Float currentTime = (Float)LayerDefaults::UNKNOWN_TIME;
    if (hasKeyframesData) {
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

    if (hasKeyframesData) {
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
} // namespace diamond::engine
