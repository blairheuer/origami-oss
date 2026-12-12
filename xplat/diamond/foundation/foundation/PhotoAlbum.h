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

#include <string>

#include <diamond/foundation/photo_library_types_generated.h>

namespace diamond::engine {
// Sync with PhotoAlbumF in photo_library.fbs
struct PhotoAlbum {
  std::string title;
  PhotoAlbumType type;
  uint32_t estimatedCount;
  uint64_t startDate;
  uint64_t endDate;

  bool operator==(const PhotoAlbum& other) const {
    return title == other.title && type == other.type &&
        estimatedCount == other.estimatedCount &&
        startDate == other.startDate && endDate == other.endDate;
  }
};
} // namespace diamond::engine
