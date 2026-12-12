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

#include <climits>
#include <iosfwd>
#include <map>
#include <string>
#include <vector>

#include <diamond/foundation/builtins.h>
#include <diamond/foundation/enum_schema_helpers.h>
#include <diamond/foundation/origami_file_version_generated.h>
#include <diamond/foundation/types.h>

namespace diamond::engine {
// Serialization of basic types

inline constexpr ID IDInvalid = 0;

inline constexpr ID IDViewerEvaluator = IDInvalid;

inline constexpr ID IDCanvasEvaluator = LONG_MAX;

// Max chunk size of resource (8000 kb)
// We don't want this to be too big that it causes memory pressure on a device
// but we also want resources to transfer in as few packets as possible.
// slightly < 8mb is chosen because it allows for additional messaging
// information without growing to be larger than 8mb causing a round up to the
// next power of 2 for allocation (16mb)
inline constexpr uint32_t ResourceChunkSize = 8000 * 1024;

inline constexpr FloatMat4 FloatMat4Identity = {{
    1,
    0,
    0,
    0,
    0,
    1,
    0,
    0,
    0,
    0,
    1,
    0,
    0,
    0,
    0,
    1,
}};

inline constexpr uint32_t rasterizerVersion = 1;

#pragma mark - Origami File Versions

// This is bumped whenever you add a newer version to origami_file_versions.fbs.
// This will be written to all files by this version of Origami to determine
// compatibility.
inline constexpr uint32_t OrigamiFileVersionCurrent =
    to_underlying(diamond::engine::OrigamiFileVersion::MAX);

// This is the oldest version of Origami that can open files saved by this
// version of Origami. Bump this rarely when a change is made that will make
// this file unreadable in older versions.
inline constexpr uint32_t OrigamiFileVersionOldestThatCanOpenThisFile =
    to_underlying(
        diamond::engine::OrigamiFileVersion::MigrateColorTypeBackToFloat);

// This is the oldest version that can be opened by this version of Origami.
// Bump this very rarely if you make a change that drops support in a major way.
inline constexpr uint32_t OrigamiFileVersionMinimumWeCanOpen = to_underlying(
    diamond::engine::OrigamiFileVersion::
        FixInconsitentVirtualSublayerComponent);

#pragma mark - Origami File Versions - REMOVING OLD MIGRATIONS WARNING PERIOD

// If we are about bump the minimum file version we can open, we might need to
// warn users before offically updating "OrigamiFileVersionMinimumWeCanOpen"
// This is the minimum file version that requires warning the users. Most likely
// also the future version for `OrigamiFileVersionMinimumWeCanOpen`.
inline constexpr uint32_t OrigamiFileVersionWarningMinimumToUpdate =
    to_underlying(
        diamond::engine::OrigamiFileVersion::AddedUnstructuredBooleanType);
} // namespace diamond::engine
