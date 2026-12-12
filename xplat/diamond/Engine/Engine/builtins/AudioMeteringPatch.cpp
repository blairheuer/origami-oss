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

#include "AudioMeteringPatch.h"

#include <diamond/foundation/Loop.h>
#include <diamond/foundation/LoopUtils.h>
#include <diamond/foundation/SoundResource.h>
#include <diamond/foundation/editor_data.h>
#include <diamond/foundation/render_sound_generated.h>
#include <diamond/foundation/subtypes.h>
#include <diamond/utils/audio.h>
#include "PatchState.h"

namespace diamond::engine {
// The maximum number of frames that we're allow to drop before assuming we
// really don't have any more samples to process and reset all values to 0. this
// number was choosen based on some testing and seems to work well
static const Integer kAudioMeteringMaxDroppedFrames = 3;

namespace {
struct AudioMeteringPatchState : PatchState {
  Integer framesWithoutValue = 0;
};

enum OutputFormat {
  OutputFormatPercent,
  OutputFormatDecibels,
};

static std::vector<std::string> OutputFormatStrings() {
  return {"Percent", "Decibels"};
}
} // namespace

std::unique_ptr<PatchState> AudioMeteringPatch::initialState() const {
  return std::make_unique<AudioMeteringPatchState>();
}

void AudioMeteringPatch::evaluate(IPatchEvaluationContext& ctx) const {
  const LoopCount inputLoopCount = ctx.loopCount();
  const Loop& inputLoopInput = ctx.readLoop(Ports::Input);
  const Loop& inputLoopFrequencyRangeCount =
      ctx.readLoop(Ports::FrequencyRangeCount);
  const Loop& inputLoopOutputFormat = ctx.readLoop(Ports::OutputFormat);

  Loop outputLoopPeakPower =
      ctx.copyOutputLoop(Ports::PeakPower, inputLoopCount);
  Loop outputLoopAveragePower =
      ctx.copyOutputLoop(Ports::AveragePower, inputLoopCount);

  // NOTE: This patch is not really designed to be looped as the last loop will
  // always overwrite these loops fully. The other outputs are weird when looped
  // as they do not get overwritten, but maintaining the behavior when
  // converting to loop aware. Do not copy and resize to the loop count.
  Loop outputLoopFFTIndex = ctx.readOutputLoop(Ports::FFTIndex);
  Loop outputLoopFFT = ctx.readOutputLoop(Ports::FFT);

  bool needsScheduleOnRunLoopNextFrame = false;
  for (LoopIndex loopIndex = 0; loopIndex < inputLoopCount; ++loopIndex) {
    const PatchIndexPath sourcePath =
        valueAtLoopIndex(inputLoopInput, loopIndex);
    const int frequencyRangeCount = static_cast<int>(static_cast<Integer>(
        valueAtLoopIndex(inputLoopFrequencyRangeCount, loopIndex)));

    // If not tracking any source, bail here, clearing outputs if this has
    // changed.
    if (sourcePath.empty()) {
      outputLoopPeakPower[loopIndex] = 0.;
      outputLoopAveragePower[loopIndex] = 0.;
      // Note: These loops are fully overwritten. See note above. Also sized
      // to frequencyRangeCount so that they are the same size regardless of
      // whether they have data.
      outputLoopFFTIndex.assign(frequencyRangeCount, Value(0));
      outputLoopFFT.assign(frequencyRangeCount, Value(0.));
      continue;
    }

    ctx.setAudioMeteringRequest(sourcePath);

    const enum OutputFormat outputFormat =
        static_cast<enum OutputFormat>(static_cast<Integer>(
            valueAtLoopIndex(inputLoopOutputFormat, loopIndex)));

    const bool outputAsPercent =
        (outputFormat == OutputFormat::OutputFormatPercent);

    auto zeroValueIfNonsensical = [](Float value) -> float {
      int fp = std::fpclassify(value);
      if (fp == FP_ZERO || fp == FP_NORMAL) {
        return static_cast<float>(value);
      } else {
        return 0.0f;
      }
    };

    auto* const state =
        static_cast<AudioMeteringPatchState*>(ctx.stateAtLoopIndex(loopIndex));

    const auto info = ctx.audioMetering(sourcePath);
    if (info.has_value()) {
      state->framesWithoutValue = 0;

      float peakPowerLevel = 0.;
      if (info->peakPowerLevel.has_value()) {
        peakPowerLevel = zeroValueIfNonsensical(*(info->peakPowerLevel));
        if (outputAsPercent) {
          peakPowerLevel = audio::DEConvertDecibelsToLinearGain(peakPowerLevel);
        }
      }

      float averagePower = 0.;
      if (info->averagePowerLevel.has_value()) {
        averagePower = zeroValueIfNonsensical(*(info->averagePowerLevel));
        if (outputAsPercent) {
          averagePower = audio::DEConvertDecibelsToLinearGain(averagePower);
        }
      }

      outputLoopPeakPower[loopIndex] = peakPowerLevel;
      outputLoopAveragePower[loopIndex] = averagePower;

      const std::vector<float> averagePowersFromFFT =
          audio::getAveragePowersFromFFT(info->fftData, frequencyRangeCount);

      const size_t count = averagePowersFromFFT.size();

      if (count == 0) {
        // No data available (mic connected but not recording).
        // Note: These loops are fully overwritten. See note above. Also sized
        // to frequencyRangeCount so that they are the same size regardless of
        // whether they have data.
        outputLoopFFTIndex.assign(frequencyRangeCount, Value(0));
        outputLoopFFT.assign(frequencyRangeCount, Value(0.));
      } else {
        // Note: These loops are fully overwritten. See note above.
        outputLoopFFTIndex = {};
        outputLoopFFTIndex.reserve(count);
        outputLoopFFT = {};
        outputLoopFFT.reserve(count);
        Integer i = 0;
        for (float averagePowerFromFFT : averagePowersFromFFT) {
          averagePowerFromFFT = zeroValueIfNonsensical(averagePowerFromFFT);
          if (outputAsPercent) {
            averagePowerFromFFT =
                audio::DEConvertDecibelsToLinearGain(averagePowerFromFFT);
          }

          outputLoopFFT.emplace_back(averagePowerFromFFT);
          outputLoopFFTIndex.emplace_back(i);
          ++i;
        }
      }
    } else {
      // We don't zero out the values unless a certain number of frames have
      // elapsed This is because we often can miss a sample or two, sending
      // values to zero in those cases produces so much variability in the data.
      if (state->framesWithoutValue >= kAudioMeteringMaxDroppedFrames) {
        outputLoopPeakPower[loopIndex] = 0.;
        outputLoopAveragePower[loopIndex] = 0.;
        // Note: These loops are fully overwritten. See note above. Also sized
        // to frequencyRangeCount so that they are the same size regardless of
        // whether they have data.
        outputLoopFFTIndex.assign(frequencyRangeCount, Value(0));
        outputLoopFFT.assign(frequencyRangeCount, Value(0.));
      }
      state->framesWithoutValue += 1;
    }

    // We only get here if we are tracking a source, so keep scheduled.
    needsScheduleOnRunLoopNextFrame = true;
  }

  ctx.writeLoop(Ports::PeakPower, std::move(outputLoopPeakPower));
  ctx.writeLoop(Ports::AveragePower, std::move(outputLoopAveragePower));
  ctx.writeLoop(Ports::FFTIndex, std::move(outputLoopFFTIndex));
  ctx.writeLoop(Ports::FFT, std::move(outputLoopFFT));

  if (needsScheduleOnRunLoopNextFrame) {
    ctx.scheduleOnRunLoopNextFrame();
  }
}

Patch AudioMeteringPatch::prototypePatch() const {
  return Patch{
      .builtin = Builtin::AUDIO_METERING,
      .name = "Audio Metering",
      .prototype = "builtin.audioMetering",
      .inputs =
          {
              Port{
                  .name = "Metering",
                  .tag = Ports::Input,
                  .typeInfo =
                      {Type::PATCH_INDEX_PATH,
                       SubtypePatchIndexPath::Connection},
                  .defaultValue = emptyPatchIndexPath(),
              },
              Port{
                  .name = "Resolution",
                  .tag = Ports::FrequencyRangeCount,
                  .typeInfo =
                      {
                          Type::INTEGER,
                          SubtypeGeneric,
                          TypeInfo::MinimumValue(3),
                      },
                  .defaultValue = Integer(3),
              },
              Port{
                  .name = "Format",
                  .tag = Ports::OutputFormat,
                  .typeInfo = TypeInfo{Type::INTEGER, SubtypeInteger::Enum},
                  .defaultValue = (Integer)OutputFormat::OutputFormatPercent,
                  .editorData =
                      PortEditorData{
                          .enumOptions = OutputFormatStrings(),
                      },
              },
          },
      .outputs =
          {Port{
               .name = "Volume",
               .tag = Ports::AveragePower,
               .typeInfo = {Type::FLOAT},
               .defaultValue = 0,
           },
           Port{
               .name = "Peak Volume",
               .tag = Ports::PeakPower,
               .typeInfo = {Type::FLOAT},
               .defaultValue = 0,
           },
           Port{
               .name = "Index",
               .tag = Ports::FFTIndex,
               .typeInfo = {Type::INTEGER, SubtypeInteger::LoopIndex},
               .editorData = PortEditorData{.hidden = true},
           },
           Port{
               .name = "Waveform Data",
               .tag = Ports::FFT,
               .typeInfo = {Type::FLOAT},
               .defaultValue = 0,
           }},
      .editorData =
          PatchEditorData{
              .libraryInfo =
                  {
                      .category = kEditorDataLibraryInfoCategoryMedia,
                  },
          },
  };
};
} // namespace diamond::engine
