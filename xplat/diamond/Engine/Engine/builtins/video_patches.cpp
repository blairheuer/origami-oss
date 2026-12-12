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

#include "video_patches.h"

#include <PreferencesEngine/Preferences.h>
#include <diamond/foundation/LoopUtils.h>
#include <diamond/foundation/VideoResource.h>
#include <diamond/foundation/layer_defaults.h>
#include <diamond/foundation/timed_asset_info.h>
#include <folly/MapUtil.h>
#include "../util/layer_port_creation.h"
#include "PatchState.h"

namespace diamond::engine {
#pragma mark - Video Utilities

struct _VideoLayerOutputs {
  Float currentTime = (Float)LayerDefaults::UNKNOWN_TIME;
  Float duration = (Float)LayerDefaults::UNKNOWN_TIME;
  FloatVec2 naturalSize = (FloatVec2)LayerDefaults::UNKNOWN_SIZE;
};

static const _VideoLayerOutputs _extractLayerOutputs(
    const IPatchEvaluationContext& ctx,
    const PatchIndexPath& patchIndexPath) {
  _VideoLayerOutputs output;
  auto timedAssetInfo = ctx.timedAsset(patchIndexPath);
  if (timedAssetInfo.has_value()) {
    const TimedAssetInfo& info = timedAssetInfo.value();
    if (info.currentTime.has_value()) {
      output.currentTime = *(info.currentTime);
    }
    if (info.duration.has_value()) {
      output.duration = *(info.duration);
    }
    if (info.naturalSize.has_value()) {
      output.naturalSize = *(info.naturalSize);
    }
  }
  return output;
}

static std::pair<bool, Float> _calculatePlayingTime(
    bool play,
    bool playing,
    Float now,
    Float currentTime,
    Float lastTime,
    Float rate,
    Float duration,
    bool loop,
    bool scrub,
    Float scrubTime) {
  if (scrub) {
    // scrub to specific time
    playing = false;
    currentTime = std::clamp(scrubTime, 0., duration);
  } else if (play && rate != 0.0) {
    // continue or start playing
    if (playing) {
      currentTime = currentTime + (now - lastTime) * rate;
    } else {
      playing = true;
    }
    // check for looping or reaching the end
    if (rate > 0.0) {
      if (duration > 0.0 && currentTime >= duration) {
        currentTime = loop ? 0.0 : duration;
      }
    } else if (rate < 0.0) {
      if (currentTime <= 0.0) {
        currentTime = loop ? duration : 0.0;
      }
    }
  } else { // !play || speed == 0.0
    // stop playing
    playing = false;
  }
  return std::make_pair(playing, currentTime);
}

#pragma mark - Video Ports

static Port makeVideoPort() {
  return makeLayerPortForTag(LayerPorts::Video, LayerDefaults::UNKNOWN_VIDEO);
}

static Port makeURLPort() {
  return makeLayerPortForTag(LayerPorts::URL, LayerDefaults::EMPTY_STRING);
}

static Port makeVideoVolumePort() {
  return makeLayerPortForTag(
      LayerPorts::Volume,
      LayerDefaults::VOLUME,
      PortEditorData{
          .category = LayerDefaults::Categories::PLAYBACK,
      });
}

static Port makeVideoPlaybackTypePort() {
  return makeLayerPortForTag(
      LayerPorts::PlaybackType,
      LayerDefaults::PLAYBACK_TYPE,
      PortEditorData{
          .category = LayerDefaults::Categories::PLAYBACK,
          .enumOptions = {
              "Synchronous", // VideoPlaybackType::SYNCHRONOUS
              "Asynchronous", // VideoPlaybackType::ASYNCHRONOUS
          }});
}

#pragma mark - VideoLayerPatch

std::vector<Patch> VideoLayerPatch::prototypePatches() const {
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
        // Main: Component
        makeVideoPort(),
        makeVideoContentModePort(),
        makeVideoPlayPort(),
        // Main: LF
        makeOpacityPort(),
        makeRadiusPort(),
        makeSmoothCornersPort(),
        // Category: Video
        makeVideoSpeedPort(),
        makeVideoLoopPort(),
        makeVideoScrubPort(),
        makeVideoScrubTimePort(),
        makeVideoVolumePort(),
        makeVideoPlaybackTypePort(),
        CATEGORY_LAYOUT_CHILD CATEGORY_STROKE CATEGORY_SHADOW CATEGORY_TRANSFORM
            CATEGORY_FILTERS};
  } else {
    inputs = {
        // Main: HF
        makeEnablePort(),
        makePositionPort(),
        makePositionTypePort(),
        makeSizePort(),
        makeAnchorPort(),
        // Main: Component
        makeVideoPort(),
        makeVideoContentModePort(),
        makeVideoPlayPort(),
        // Main: LF
        makeOpacityPort(),
        makeRadiusPort(),
        makeSmoothCornersPort(),
        // Category: Video
        makeVideoSpeedPort(),
        makeVideoLoopPort(),
        makeVideoScrubPort(),
        makeVideoScrubTimePort(),
        makeVideoVolumePort(),
        makeVideoPlaybackTypePort(),
        CATEGORY_LAYOUT_CHILD CATEGORY_STROKE CATEGORY_SHADOW CATEGORY_TRANSFORM
            CATEGORY_FILTERS};
  }
  return {
      Patch{
          .builtin = Builtin::VIDEO_LAYER,
          .name = "Video File",
          .prototype = "builtin.layer.video",
          .inputs = std::move(inputs),
          .outputs =
              {
                  makeVideoCurrentTimeOutputPort(),
                  makeVideoDurationOutputPort(),
                  makeVideoNaturalSizeOutputPort(),
                  makeVideoAudioMeteringOutputPort(),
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
      },
  };
}

struct VideoLayerPatchState : PatchState {
  bool playing = false;
  Float currentTime = 0.0;
  Float lastTime = 0.0;
};

std::unique_ptr<PatchState> VideoLayerPatch::initialState() const {
  return std::make_unique<VideoLayerPatchState>();
};

void VideoLayerPatch::evaluate(IPatchEvaluationContext& ctx) const {
  const Float now = ctx.frameTime();

  const LoopCount inputLoopCount = ctx.loopCount();
  const Loop& inputLoopEnable = ctx.readLoop(LayerPorts::Enable);
  const Loop& inputLoopPlay = ctx.readLoop(LayerPorts::Play);
  const Loop& inputLoopRate = ctx.readLoop(LayerPorts::Rate);
  const Loop& inputLoopScrub = ctx.readLoop(LayerPorts::Scrub);
  const Loop& inputLoopPlaybackType = ctx.readLoop(LayerPorts::PlaybackType);
  const Loop& inputLoopLooped = ctx.readLoop(LayerPorts::Loop);
  const Loop& inputLoopScrubTime = ctx.readLoop(LayerPorts::ScrubTime);

  Loop outputLoopCurrentTime;
  outputLoopCurrentTime.reserve(inputLoopCount);
  Loop outputLoopDuration;
  outputLoopDuration.reserve(inputLoopCount);
  Loop outputLoopNaturalSize;
  outputLoopNaturalSize.reserve(inputLoopCount);
  Loop outputLoopAudioMetering;
  outputLoopAudioMetering.reserve(inputLoopCount);

  bool needsScheduleOnRunLoopNextFrame = false;
  for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
    PatchIndexPath patchIndexPath = ctx.patchIndexPathAtLoopIndex(loopIndex);
    auto* const state =
        static_cast<VideoLayerPatchState*>(ctx.stateAtLoopIndex(loopIndex));

    bool playing = false;
    Float currentTime = 0.;
    Float lastTime = 0.;
    Float duration = 0.;
    FloatVec2 naturalSize = FloatVec2Zero;

    // Evaluate only if enabled for this loop index.
    if (valueAtLoopIndex(inputLoopEnable, loopIndex)) {
      const bool play = valueAtLoopIndex(inputLoopPlay, loopIndex);
      const Float rate = valueAtLoopIndex(inputLoopRate, loopIndex);
      const bool scrub = valueAtLoopIndex(inputLoopScrub, loopIndex);
      const VideoPlaybackType playback =
          static_cast<VideoPlaybackType>(static_cast<Integer>(
              valueAtLoopIndex(inputLoopPlaybackType, loopIndex)));

      const auto videoOutput = _extractLayerOutputs(ctx, patchIndexPath);
      duration = videoOutput.duration;
      naturalSize = videoOutput.naturalSize;

      const auto playingAndTime = _calculatePlayingTime(
          play,
          state->playing,
          now,
          state->currentTime,
          state->lastTime,
          rate,
          videoOutput.duration,
          valueAtLoopIndex(inputLoopLooped, loopIndex),
          scrub,
          valueAtLoopIndex(inputLoopScrubTime, loopIndex));

      playing = playingAndTime.first;
      currentTime = playingAndTime.second;
      lastTime = now;

      // Do some adjustments to current time if not scrubbing.
      if (!scrub) {
        // If the video changed, then we start back at the beginning.
        if (ctx.isDirtyAtLoopIndex(LayerPorts::Video, loopIndex)) {
          currentTime = 0;
        }
        // If asynchronous playback, then use the time from the video player.
        if (playback == VideoPlaybackType::ASYNCHRONOUS) {
          currentTime = videoOutput.currentTime;
        }
      }

      // Only need to schedule again if enabled (already checked) and actually
      // playing. Otherwise, the values should be static unless an input
      // changes, which will schedule us.
      if (playing) {
        needsScheduleOnRunLoopNextFrame = true;
      }
    }

    state->playing = playing;
    state->currentTime = currentTime;
    state->lastTime = lastTime;

    outputLoopCurrentTime.emplace_back(currentTime);
    outputLoopDuration.emplace_back(duration);
    outputLoopNaturalSize.emplace_back(naturalSize);
    outputLoopAudioMetering.emplace_back(std::move(patchIndexPath));
  }

  ctx.writeLoop(LayerPorts::CurrentTime, std::move(outputLoopCurrentTime));
  ctx.writeLoop(LayerPorts::Duration, std::move(outputLoopDuration));
  ctx.writeLoop(LayerPorts::NaturalSize, std::move(outputLoopNaturalSize));
  ctx.writeLoop(LayerPorts::AudioMetering, std::move(outputLoopAudioMetering));

  if (needsScheduleOnRunLoopNextFrame) {
    ctx.scheduleOnRunLoopNextFrame();
  }
}

#pragma mark - HLS

std::vector<Patch> HLSLayerPatch::prototypePatches() const {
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
        // Main: Component
        makeURLPort(),
        makeVideoPlayPort(),
        makeVideoContentModePort(),
        // Main: LF
        makeOpacityPort(),
        makeRadiusPort(),
        makeSmoothCornersPort(),
        // Category: Video
        makeVideoSpeedPort(),
        makeVideoLoopPort(),
        makeVideoScrubPort(),
        makeVideoScrubTimePort(),
        makeVideoVolumePort(),
        CATEGORY_LAYOUT_CHILD CATEGORY_STROKE CATEGORY_SHADOW CATEGORY_TRANSFORM
            CATEGORY_FILTERS};
  } else {
    inputs = {
        // Main: HF
        makeEnablePort(),
        makePositionPort(),
        makePositionTypePort(),
        makeSizePort(),
        makeAnchorPort(),
        // Main: Component
        makeURLPort(),
        makeVideoPlayPort(),
        makeVideoContentModePort(),
        // Main: LF
        makeOpacityPort(),
        makeRadiusPort(),
        makeSmoothCornersPort(),
        // Category: Video
        makeVideoSpeedPort(),
        makeVideoLoopPort(),
        makeVideoScrubPort(),
        makeVideoScrubTimePort(),
        makeVideoVolumePort(),
        CATEGORY_LAYOUT_CHILD CATEGORY_STROKE CATEGORY_SHADOW CATEGORY_TRANSFORM
            CATEGORY_FILTERS};
  }
  return {
      Patch{
          .builtin = Builtin::HLS_LAYER,
          .name = "Video Stream",
          .prototype = "builtin.layer.hls",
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
      },
  };
}

void HLSLayerPatch::evaluate(IPatchEvaluationContext& ctx) const {
  const LoopCount inputLoopCount = ctx.loopCount();
  const Loop& inputLoopEnable = ctx.readLoop(LayerPorts::Enable);
  const Loop& inputLoopPlay = ctx.readLoop(LayerPorts::Play);

  Loop outputLoopCurrentTime;
  outputLoopCurrentTime.reserve(inputLoopCount);
  Loop outputLoopDuration;
  outputLoopDuration.reserve(inputLoopCount);
  Loop outputLoopNaturalSize;
  outputLoopNaturalSize.reserve(inputLoopCount);
  Loop outputLoopAudioMetering;
  outputLoopAudioMetering.reserve(inputLoopCount);

  bool needsScheduleOnRunLoopNextFrame = false;
  for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
    PatchIndexPath patchIndexPath = ctx.patchIndexPathAtLoopIndex(loopIndex);

    Float currentTime = 0.;
    Float duration = 0.;
    FloatVec2 naturalSize = FloatVec2Zero;

    // Evaluate only if enabled for this loop index.
    if (valueAtLoopIndex(inputLoopEnable, loopIndex)) {
      const auto videoOutput = _extractLayerOutputs(ctx, patchIndexPath);

      currentTime = videoOutput.currentTime;
      duration = videoOutput.duration;
      naturalSize = videoOutput.naturalSize;

      // Only need to schedule again if enabled (already checked) and actually
      // playing. Otherwise, the values should be static unless an input
      // changes, which will schedule us.
      if (valueAtLoopIndex(inputLoopPlay, loopIndex)) {
        needsScheduleOnRunLoopNextFrame = true;
      }
    }

    outputLoopCurrentTime.emplace_back(currentTime);
    outputLoopDuration.emplace_back(duration);
    outputLoopNaturalSize.emplace_back(naturalSize);
    outputLoopAudioMetering.emplace_back(std::move(patchIndexPath));
  }

  ctx.writeLoop(LayerPorts::CurrentTime, std::move(outputLoopCurrentTime));
  ctx.writeLoop(LayerPorts::Duration, std::move(outputLoopDuration));
  ctx.writeLoop(LayerPorts::NaturalSize, std::move(outputLoopNaturalSize));
  ctx.writeLoop(LayerPorts::AudioMetering, std::move(outputLoopAudioMetering));

  if (needsScheduleOnRunLoopNextFrame) {
    ctx.scheduleOnRunLoopNextFrame();
  }
}

#pragma mark - Video Info

PortTag VideoInfoPatch::loopedByLayerPortTag(void) const {
  return LayerPorts::LayerID;
}

const folly::F14FastSet<PatchObservedEvent>& VideoInfoPatch::observedEvents(
    void) const {
  static folly::F14FastSet<PatchObservedEvent> observedEvents = {
      PatchObservedEvent::LayerInfo,
      PatchObservedEvent::LayerLoopCount,
  };
  return observedEvents;
}

void VideoInfoPatch::evaluate(IPatchEvaluationContext& ctx) const {
  const LoopCount inputLoopCount = ctx.loopCount();
  const Loop& inputLoopLayerID = ctx.readLoop(LayerPorts::LayerID);

  Loop outputLoopDuration;
  outputLoopDuration.reserve(inputLoopCount);
  Loop outputLoopCurrentTime;
  outputLoopCurrentTime.reserve(inputLoopCount);

  bool needsScheduleOnRunLoopNextFrame = false;
  for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
    const auto layerPatchIndexPath =
        ctx.layerPatchIndexPathFromLoop(inputLoopLayerID, loopIndex);

    if (ctx.isDirtyAtLoopIndex(LayerPorts::LayerID, loopIndex)) {
      if (layerPatchIndexPath.empty()) {
        ctx.clearObservedLayerPath(loopIndex);
      } else {
        ctx.setObservedLayerPath(layerPatchIndexPath, loopIndex);
      }
    }

    Float duration = LayerDefaults::UNKNOWN_TIME;
    Float currentTime = LayerDefaults::UNKNOWN_TIME;

    if (ctx.isFirstFrame()) {
      // Layers are always a frame behind, so skip the first frame and run on
      // the next one.
      needsScheduleOnRunLoopNextFrame = true;
    } else {
      // If we have any video information, then use it.
      const RenderLayer& videoLayer =
          ctx.getLayerMustCheckIfValid(layerPatchIndexPath);
      if (videoLayer.isValid()) {
        if (const auto& settings = videoLayer.video; settings.has_value()) {
          duration = settings->duration;
          currentTime = settings->currentTime;
        }
      }
    }

    outputLoopDuration.emplace_back(duration);
    outputLoopCurrentTime.emplace_back(currentTime);
  }

  ctx.writeLoop(LayerPorts::Duration, std::move(outputLoopDuration));
  ctx.writeLoop(LayerPorts::CurrentTime, std::move(outputLoopCurrentTime));

  if (needsScheduleOnRunLoopNextFrame) {
    ctx.scheduleOnRunLoopNextFrame();
  }
}

Patch VideoInfoPatch::prototypePatch() const {
  return {
      .builtin = Builtin::VIDEO_INFO,
      .name = "Video Info",
      .inputs =
          {
              Port{
                  .name = "Layer",
                  .tag = LayerPorts::LayerID,
                  .typeInfo =
                      {Type::UNSTRUCTURED, SubtypeUnstructured::LayerID},
                  .defaultValue = Unstructured(IDInvalid),
              },
          },
      .outputs =
          {
              Port{
                  .name = "Duration",
                  .tag = LayerPorts::Duration,
                  .typeInfo = {Type::FLOAT, SubtypeFloat::Duration},
                  .defaultValue = LayerDefaults::UNKNOWN_TIME,
              },
              Port{
                  .name = "Current Time",
                  .tag = LayerPorts::CurrentTime,
                  .typeInfo = {Type::FLOAT, SubtypeFloat::Duration},
                  .defaultValue = LayerDefaults::UNKNOWN_TIME,
              },
          },
      .editorData =
          PatchEditorData{
              .libraryInfo =
                  {
                      .category = kEditorDataLibraryInfoCategoryMedia,
                  },
          },
  };
}
} // namespace diamond::engine
