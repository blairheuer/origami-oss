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

#include <diamond/foundation/ResourceInfo_generated.h>
#include <diamond/foundation/defs.h>

namespace diamond::engine {
// Looking for the following enums and structs Please refer to ResourceInfo.fbs
// ResourceFileType
// ImageFormat
// MediaContainer
// DataFileFormat
// ResourceInfo

struct ResourceFile {
  ResourceFileType type = ResourceFileType::INVALID;
  std::vector<uint8_t> data = {};
  /* The filename of the object in the cache, not including the cache path */
  std::string cacheFileName;
  /* The path where this file was originally loaded from, this may be a full
   * path to the cache if that's where this file was loaded from, or a path to a
   * file somewhere else (e.g. A library patch bundle) */
  std::string sourceFilePath = {};
  SizeType dataOffset = 0;
  SizeType dataSize = 0;

  ResourceFile withoutData() const {
    return {
        .type = type,
        .cacheFileName = cacheFileName,
        .sourceFilePath = sourceFilePath};
  }

  ResourceFile withDataInRange(size_t startRange, size_t dataLength) const {
    size_t end = (startRange + dataLength);
    if (end >= data.size()) {
      end = data.size();
      dataLength = end - startRange;
    }

    return {
        .type = type,
        .data = std::vector<uint8_t>(&data[startRange], &data[end]),
        .cacheFileName = cacheFileName,
        .sourceFilePath = sourceFilePath,
        .dataOffset = startRange,
        .dataSize = dataLength,
    };
  }

  // Helper function for loading an image resource from raw data pointer.
  static std::shared_ptr<ResourceFile> fromData(
      const unsigned char* dataPtr,
      const SizeType dataSize,
      std::string cacheName);

  // Helper function for loading an image resource from std::string.
  static std::shared_ptr<ResourceFile> fromString(
      const std::string& data,
      std::string cacheName);
};

inline bool operator<(const ResourceFile& lhs, const ResourceFile& rhs) {
  return lhs.cacheFileName < rhs.cacheFileName;
}

ImageFormat imageFormatForExtension(std::string type);

std::string extensionForImageFormat(ImageFormat format);

MediaContainer mediaContainerForExtension(std::string extension);

std::string extensionForMediaContainer(MediaContainer container);
} // namespace diamond::engine
