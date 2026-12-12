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

#include <cstdint>
#include <optional>
#include <string>
#include <vector>

namespace diamond::zip {

/// Reads a zip archive held in memory. Supports stored and deflated entries;
/// rejects zip64, encrypted entries, entries larger than `maxEntrySize`, and
/// entries whose size or CRC does not match the central directory.
class ZipReader final {
public:
  struct Entry {
    std::string name;
    uint16_t method = 0;
    uint16_t flags = 0;
    uint32_t crc32 = 0;
    uint64_t compressedSize = 0;
    uint64_t uncompressedSize = 0;
    uint64_t localHeaderOffset = 0;

    [[nodiscard]] bool isDirectory() const
    {
      return !name.empty() && name.back() == '/';
    }
  };

  /// Returns nullopt if the file cannot be read or is not a supported zip.
  static std::optional<ZipReader> fromFile(const std::string &path, uint64_t maxEntrySize);

  /// Returns nullopt if the bytes are not a supported zip.
  static std::optional<ZipReader> fromBytes(std::string bytes, uint64_t maxEntrySize);

  [[nodiscard]] const std::vector<Entry> &entries() const
  {
    return entries_;
  }

  /// The entry's uncompressed contents, or nullopt if it cannot be extracted.
  [[nodiscard]] std::optional<std::string> extract(const Entry &entry) const;

private:
  ZipReader(std::string bytes, uint64_t maxEntrySize)
    : bytes_(std::move(bytes))
    , maxEntrySize_(maxEntrySize)
  {
  }

  [[nodiscard]] bool readCentralDirectory();

  std::string bytes_;
  uint64_t maxEntrySize_;
  std::vector<Entry> entries_;
};

} // namespace diamond::zip
