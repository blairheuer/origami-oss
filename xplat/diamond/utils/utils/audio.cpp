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

#include "audio.h"

#include <array>
#include <cfloat>
#include <cmath>

namespace diamond::audio {
float DEConvertDecibelsToLinearGain(float volumeInDecibels) {
  int fp = std::fpclassify(volumeInDecibels);
  if (!(fp == FP_ZERO || fp == FP_NORMAL)) {
    return 0.0f;
  }
  return powf(10.0f, volumeInDecibels / 20.0f);
}

inline void _computeAveragePowersInFrequencyRange(
    const std::pair<float, float>& frequencyRange,
    const int subdivisionCount,
    const std::vector<float>& buffer,
    const float sampleRate,
    std::vector<float>& averagePowers) {
  if (buffer.empty()) {
    return;
  }

  // For each sub frequency range, go through and compute the average frequency
  // volume (in dB).
  for (int i = 0; i < subdivisionCount; i++) {
    const float frequencyRangeSliceSize =
        (frequencyRange.second - frequencyRange.first) /
        static_cast<float>(subdivisionCount);

    // Convert the lower and upper bounds of the frequency range to percentages
    // of the total amount (i.e. there's 20050 possible frequencies, so
    // floor(frequency / total) is the index that contains it).
    const std::array<float, 2> percentRange = {
        (frequencyRange.first + (i * frequencyRangeSliceSize)) / sampleRate,
        (frequencyRange.first + ((i + 1) * frequencyRangeSliceSize)) /
            sampleRate,
    };
    const std::array<int, 2> indexRange = {
        (int)floor(percentRange[0] * buffer.size()),
        (int)floor(percentRange[1] * buffer.size())};

    // Average them all together by adding and then dividing by the total
    // number.
    float avg = 0.0f;
    for (int sampleIndex = indexRange[0]; sampleIndex < indexRange[1];
         sampleIndex++) {
      avg += buffer[sampleIndex];
    }

    // Sometimes the ranges can be super small, so if there's only one bar in
    // that range, it doesn't make sense to take the average. The average will
    // just be that bar in that range.
    if ((indexRange[1] - indexRange[0]) > 0) {
      avg /= static_cast<float>(indexRange[1] - indexRange[0]);
    } else {
      avg = buffer[indexRange[0]];
    }

    // Add the computed power to the vector passed in.
    averagePowers.push_back(avg);
  }
}

std::vector<float> getAveragePowersFromFFT(
    const std::vector<float>& fft,
    const int frequencyRangeCount) {
  const float sampleRate = 22050.0f;

  // low 20-250hz
  const std::pair<float, float> lowFrequencyRange = {0.0f, 250.0f};

  // mid 250-2500hz
  const std::pair<float, float> midFrequencyRange = {250.0f, 4000.0f};

  // high 4000-20000hz
  const std::pair<float, float> highFrequencyRange = {4000.0f, 6000.0f};

  // Compute the averages of each frequency range.
  // Each index represents a bucket of frequencies in range of frequencies from
  // 0 to 22050hz (based on the size of the FFT, i.e. if the FFT is 256, that
  // means there's 256 buckets with 22050 / 256 frequencies in them).
  std::vector<float> frequencyRangeVolumes;
  frequencyRangeVolumes.reserve(frequencyRangeCount);

  // Since you can arbitrarily specify the number of frequency ranges to show
  // (i.e. the audio bars), we map the number of audio bars onto the frequency
  // ranges outlined below. We do this by splitting up each frequency range
  // (i.e. low is 20hz-250hz) into smaller sub ranges depending on how the
  // number of audio bars is spread (i.e. if 12 is passed in, low would be split
  // into 4 smaller ranges, mid the same, and high the same). Any overflow we
  // just put into the last frequency range since that one doesn't matter as
  // much. If the range is higher than 9, the low end gets way too same-y so we
  // just linearly split the bands across the entire range instead.
  if (frequencyRangeCount < 10) {
    int subdivisions =
        static_cast<int>(floor(static_cast<float>(frequencyRangeCount) / 3.0));
    int lowSubdivisions = subdivisions;
    int midSubdivisions = subdivisions;
    int highSubdivisions = subdivisions + (frequencyRangeCount % 3);

    _computeAveragePowersInFrequencyRange(
        lowFrequencyRange,
        lowSubdivisions,
        fft,
        sampleRate,
        frequencyRangeVolumes);

    _computeAveragePowersInFrequencyRange(
        midFrequencyRange,
        midSubdivisions,
        fft,
        sampleRate,
        frequencyRangeVolumes);

    _computeAveragePowersInFrequencyRange(
        highFrequencyRange,
        highSubdivisions,
        fft,
        sampleRate,
        frequencyRangeVolumes);
  } else {
    _computeAveragePowersInFrequencyRange(
        {20.0f, 22000.0f},
        frequencyRangeCount,
        fft,
        sampleRate,
        frequencyRangeVolumes);
  }

  return frequencyRangeVolumes;
}
} // namespace diamond::audio
