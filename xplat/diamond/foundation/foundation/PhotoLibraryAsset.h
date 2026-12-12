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

#include <diamond/foundation/photo_library_types_generated.h>
#include <diamond/foundation/types.h>
#include <diamond/utils/math.h>

namespace diamond::engine {
// Sync with PhotoLibraryAssetF in photo_library.fbs
struct PhotoLibraryAsset {
  uint64_t identifier;
  PhotoLibraryAssetType type;
  FloatVec2 naturalSize;
  uint64_t creationDate;
  double duration;
  bool isFavorite;
  std::string filePath;

  bool operator==(const PhotoLibraryAsset& other) const {
    return identifier == other.identifier && type == other.type &&
        naturalSize == other.naturalSize &&
        creationDate == other.creationDate &&
        diamond::math::FloatsEqual(duration, other.duration) &&
        isFavorite == other.isFavorite;
  }
};
} // namespace diamond::engine
