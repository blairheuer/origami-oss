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

#include "Keyframes1Patch.h"

#include <PreferencesEngine/Preferences.h>
#include <diamond/foundation/LoopUtils.h>
#include <diamond/foundation/editor_data.h>
#include <diamond/foundation/layer_defaults.h>
#include <diamond/foundation/timed_asset_info.h>
#include "../util/layer_port_creation.h"
#include "PatchState.h"

namespace diamond::engine {
struct Keyframes1VectorInfo {
  FloatVec2 naturalSize = {0, 0};
  Integer animationFrameCount = 0;
  Integer frameRate = 0;

  Keyframes1VectorInfo() : naturalSize({0, 0}) {};

  Keyframes1VectorInfo(const Unstructured& vecData) {
    // Extracts the relevant information from the Dictionary
    if (vecData.type() != Unstructured::Type::MAP) {
      return;
    }
    const auto& vectorMap = vecData.asMap();

    // frame_rate
    if (const auto it = vectorMap.find("frame_rate"); it != vectorMap.cend()) {
      this->frameRate = it->second.asInteger();
    }
    // animation_frame_count
    if (const auto it = vectorMap.find("animation_frame_count");
        it != vectorMap.cend()) {
      this->animationFrameCount = it->second.asInteger();
    }
    // canvas_size
    if (const auto it = vectorMap.find("canvas_size"); it != vectorMap.cend()) {
      const auto& canvasArr = it->second.asArray();
      const Float width = !canvasArr.empty() ? canvasArr.at(0).asFloat() : 0.;
      const Float height =
          canvasArr.size() > 1 ? canvasArr.at(1).asFloat() : 0.;
      this->naturalSize = {width, height};
    }
  }

  bool isValid() const {
    return !(
        frameRate <= 0 || animationFrameCount <= 0 || naturalSize.x <= 0 ||
        naturalSize.y <= 0);
  }

  Float duration() const {
    return (Float)animationFrameCount / (Float)frameRate;
  }
};

static Port makeKeyframeVectorDataPort() {
  return Port{
      .name = "Vector Data",
      .tag = LayerPorts::VectorData,
      .typeInfo = {Type::UNSTRUCTURED},
      .defaultValue = Unstructured::empty(),
      .editorData = PortEditorData{.hiddenValue = false},
  };
}

std::vector<Patch> Keyframes1Patch::prototypePatches() const {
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
        makeKeyframeVectorDataPort(),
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
        makeKeyframeVectorDataPort(),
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
      .builtin = Builtin::KEYFRAMES1_LAYER,
      .name = "Video Keyframes",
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

void Keyframes1Patch::evaluate(IPatchEvaluationContext& ctx) const {
  const LoopCount inputLoopCount = ctx.loopCount();
  const Loop& inputLoopVectorData = ctx.readLoop(LayerPorts::VectorData);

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

    // Update duration/naturalSize when the vector data changes.
    if (ctx.isDirtyAtLoopIndex(LayerPorts::VectorData, loopIndex)) {
      Float duration = (Float)LayerDefaults::UNKNOWN_TIME;
      FloatVec2 naturalSize = (FloatVec2)LayerDefaults::UNKNOWN_SIZE;

      // We only need to inspect the vector information when the vector data has
      // changed Otherwise we can use the stored one.
      const Value& value = valueAtLoopIndex(inputLoopVectorData, loopIndex);
      const auto uu = value.asUnstructuredRefOrCopy();
      const Keyframes1VectorInfo keyframesInfo =
          Keyframes1VectorInfo(uu.unstructured);
      if (keyframesInfo.isValid()) {
        duration = keyframesInfo.duration();
        naturalSize = keyframesInfo.naturalSize;
        hasKeyframesData = true;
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
