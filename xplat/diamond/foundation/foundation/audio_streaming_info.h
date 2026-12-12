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

#pragma once

#include <map>
#include <optional>

#include <diamond/foundation/Loop.h>
#include <diamond/foundation/PatchIndexPath.h>
#include <diamond/foundation/types.h>
#include <diamond/utils/hash.h>
#include <folly/container/F14Map-fwd.h>

namespace diamond::engine {

struct AudioStreamingInfoF;
struct AudioStreamingFormatF;

struct AudioStreamingFormat {
  std::string sampleType;
  UInteger channels;
  double sampleRate;

  bool operator==(const AudioStreamingFormat& other) const {
    return channels == other.channels && sampleRate == other.sampleRate &&
        sampleType == other.sampleType;
  }

  Unstructured asUnstructured() const {
    Unstructured::Map u = Unstructured::Map{
        {"sampleType", sampleType.c_str()},
        {"channels", Unstructured(static_cast<Integer>(channels))},
        {"sampleRate", sampleRate},
    };
    return u;
  }
};

struct AudioStreamingInfo {
  AudioStreamingFormat format;
  RawData rawData;

  bool operator==(const AudioStreamingInfo& other) const {
    return rawData == other.rawData && format == other.format;
  }

  bool operator!=(const AudioStreamingInfo& other) const {
    return !(*this == other);
  }
};

typedef folly::F14FastMap<
    diamond::engine::PatchIndexPath,
    diamond::engine::AudioStreamingInfo>
    AudioStreamingInfoMap;
} // namespace diamond::engine

namespace std {
template <>
struct hash<diamond::engine::AudioStreamingInfo> {
  size_t operator()(diamond::engine::AudioStreamingInfo const& s) const {
    size_t seed = 0;
    diamond::hash_combine(seed, s.format.sampleType);
    diamond::hash_combine(seed, s.format.channels);
    diamond::hash_combine(seed, s.format.sampleRate);
    diamond::hash_combine(seed, s.rawData);
    return seed;
  }
};
} // namespace std
