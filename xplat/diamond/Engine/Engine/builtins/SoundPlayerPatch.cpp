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

#include "SoundPlayerPatch.h"

#include <diamond/foundation/Loop.h>
#include <diamond/foundation/LoopUtils.h>
#include <diamond/foundation/SoundResource.h>
#include <diamond/foundation/render_sound_generated.h>
#include <diamond/foundation/subtypes.h>
#include <diamond/foundation/timed_asset_info.h>
#include <folly/MapUtil.h>

namespace diamond::engine {

/// NOTE: SoundPlayerPatch needs the type/subtype combos declared here for the
/// template to work in the implementation file.
template void SoundPlayerPatch::evaluateType<Type::SOUND, 0>(
    IPatchEvaluationContext& ctx) const;
template void SoundPlayerPatch::evaluateType<Type::RAW_DATA, 0>(
    IPatchEvaluationContext& ctx) const;

template <enum Type T, Subtype S>
void SoundPlayerPatch::evaluateType(IPatchEvaluationContext& ctx) const {
  const bool isStreamingVariant = T == Type::RAW_DATA;

  const LoopCount inputLoopCount = ctx.loopCount();

  const Loop& inputLoopSound =
      isStreamingVariant ? nullLoop() : ctx.readLoop(Ports::Sound);
  const Loop& inputLoopPlay = ctx.readLoop(Ports::Play);
  const Loop& inputLoopReset =
      isStreamingVariant ? nullLoop() : ctx.readLoop(Ports::Reset);
  const Loop& inputLoopLooped =
      isStreamingVariant ? nullLoop() : ctx.readLoop(Ports::Looped);

  const Loop& inputLoopAudioRawData =
      isStreamingVariant ? ctx.readLoop(Ports::AudioRawData) : nullLoop();
  const Loop& inputLoopAudioFormat =
      isStreamingVariant ? ctx.readLoop(Ports::AudioFormat) : nullLoop();

  const Loop& inputLoopSettings = ctx.readLoop(Ports::Settings);

  Loop outputLoopAudioMetering;
  outputLoopAudioMetering.reserve(inputLoopCount);

  Loop outputLoopCurrentTime;
  Loop outputLoopDuration;
  if (!isStreamingVariant) {
    outputLoopCurrentTime.reserve(inputLoopCount);
    outputLoopDuration.reserve(inputLoopCount);
  }

  // We do not keep a loop of the raw data, so we need to reduce it to one value
  // by appending if there is more than one value in the loop.
  // We also just take the first format value, as it could be looped with the
  // raw data, but it should be all the same format and should not loop the
  // patch.
  Unstructured::Map formatMap;
  Value inputValueAudioRawData;
  if (isStreamingVariant) {
    // Since the raw data port is not looped, it only ever has data for the
    // zeroth loop and will think that all subsequent loop indices are dirty
    // always, so just check the first one to know if we should use it.
    if (ctx.isDirtyAtLoopIndex(Ports::AudioRawData, 0)) {
      RawData rawData = RawData();
      for (LoopIndex loopIndex = 0; loopIndex < inputLoopAudioRawData.size();
           ++loopIndex) {
        const auto& nextValue =
            valueAtLoopIndex(inputLoopAudioRawData, loopIndex);
        rawData.appendWithMove(static_cast<RawData>(nextValue));
      }
      inputValueAudioRawData = Value(std::move(rawData));
    }

    // Always just take the first audio format.
    const Value& inputValueAudioFormat =
        valueAtLoopIndex(inputLoopAudioFormat, 0);
    const auto uuFormat = inputValueAudioFormat.asUnstructuredRefOrCopy();
    formatMap = uuFormat.unstructured.asMap();
  }

  for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
    PatchIndexPath patchIndexPath = ctx.patchIndexPathAtLoopIndex(loopIndex);

    // Default values for values specified in settings patch.
    SoundSettings soundSettings = {
        .playerPath = patchIndexPath,
        .volume = 1.0,
        .rate = 1.0,
        .pitch = 1.0,
        .pan = 0.0,
    };

    // Load values from settings patch if specified.
    const Value& playerSettings =
        valueAtLoopIndex(inputLoopSettings, loopIndex);
    const auto uu = playerSettings.asUnstructuredRefOrCopy();
    const auto& playerSettingsMap = uu.unstructured.asMap();
    if (!playerSettingsMap.empty()) {
      // Rate
      if (const auto it = playerSettingsMap.find("Rate");
          it != playerSettingsMap.cend()) {
        soundSettings.rate = it->second.asFloat();
      }
      // Pitch
      if (const auto it = playerSettingsMap.find("Pitch");
          it != playerSettingsMap.cend()) {
        soundSettings.pitch = it->second.asFloat();
      }
      // Volume
      if (const auto it = playerSettingsMap.find("Volume");
          it != playerSettingsMap.cend()) {
        soundSettings.volume = it->second.asFloat();
      }
      // Pan
      if (const auto it = playerSettingsMap.find("Pan");
          it != playerSettingsMap.cend()) {
        soundSettings.pan = it->second.asFloat();
      }
    }

    soundSettings.play = valueAtLoopIndex(inputLoopPlay, loopIndex);

    if (isStreamingVariant) {
      // Stream specific sound settings.
      soundSettings.type = SoundPlaybackType::RAW_DATA;
      AudioStreamingFormat format = {
          .sampleType = "",
          .channels = 0,
          .sampleRate = 0.0,
      };
      if (!formatMap.empty()) {
        format.sampleType =
            folly::get_default(
                formatMap,
                EnumNameAudioFormatKeys(AudioFormatKeys::sampleType),
                Unstructured(""))
                .asString();
        format.channels =
            folly::get_default(
                formatMap,
                EnumNameAudioFormatKeys(AudioFormatKeys::channels),
                Unstructured(static_cast<Integer>(0)))
                .asInteger();
        format.sampleRate =
            folly::get_default(
                formatMap,
                EnumNameAudioFormatKeys(AudioFormatKeys::sampleRate),
                Unstructured(static_cast<Float>(0)))
                .asFloat();
      }
      soundSettings.format = format;
      soundSettings.rawData = inputValueAudioRawData;
    } else {
      // Sound specific sound settings.
      soundSettings.type = SoundPlaybackType::SOUND_RESOURCE;
      soundSettings.sound = valueAtLoopIndex(inputLoopSound, loopIndex);
      soundSettings.play = valueAtLoopIndex(inputLoopPlay, loopIndex);
      soundSettings.reset = ctx.isDirtyAtLoopIndex(Ports::Reset, loopIndex) &&
          valueAtLoopIndex(inputLoopReset, loopIndex);
      soundSettings.loop = valueAtLoopIndex(inputLoopLooped, loopIndex);

      // Grab current time and duration from timed asset, if available.
      Float currentTime = 0.0;
      Float duration = 0.0;
      const auto timedAsset = ctx.timedAsset(patchIndexPath);
      if (timedAsset.has_value()) {
        const auto& info = timedAsset.value();
        currentTime = info.currentTime.value_or(0.);
        duration = info.duration.value_or(0.);
      }

      outputLoopCurrentTime.emplace_back(currentTime);
      outputLoopDuration.emplace_back(duration);
    }

    ctx.addPlayingSoundSettings(std::move(soundSettings));

    // Sound player use the actual PatchIndexPath for the Sound Player as the
    // Audio Metering identifier
    outputLoopAudioMetering.emplace_back(std::move(patchIndexPath));
  }

  ctx.writeLoop(Ports::AudioMetering, std::move(outputLoopAudioMetering));

  if (!isStreamingVariant) {
    ctx.writeLoop(Ports::CurrentTime, std::move(outputLoopCurrentTime));
    ctx.writeLoop(Ports::Duration, std::move(outputLoopDuration));
  }
}
} // namespace diamond::engine
