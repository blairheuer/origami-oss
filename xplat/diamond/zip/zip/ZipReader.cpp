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

#include "ZipReader.h"

#include <algorithm>
#include <fstream>
#include <iterator>
#include <utility>

#include <zlib.h>

namespace diamond::zip {
namespace {

constexpr uint32_t kEndOfCentralDirectorySignature = 0x06054b50;
constexpr uint32_t kCentralDirectorySignature = 0x02014b50;
constexpr uint32_t kLocalHeaderSignature = 0x04034b50;
constexpr size_t kEndOfCentralDirectorySize = 22;
constexpr size_t kCentralDirectoryHeaderSize = 46;
constexpr size_t kLocalHeaderSize = 30;
constexpr size_t kMaxCommentSize = 0xFFFF;
constexpr uint16_t kMethodStored = 0;
constexpr uint16_t kMethodDeflated = 8;
constexpr uint16_t kFlagEncrypted = 0x0001;
constexpr uint32_t kZip64Marker = 0xFFFFFFFF;

uint16_t read16(const std::string &bytes, size_t offset)
{
  return static_cast<uint16_t>(static_cast<uint8_t>(bytes[offset]) | (static_cast<uint8_t>(bytes[offset + 1]) << 8));
}

uint32_t read32(const std::string &bytes, size_t offset)
{
  return static_cast<uint32_t>(read16(bytes, offset)) | (static_cast<uint32_t>(read16(bytes, offset + 2)) << 16);
}

std::optional<std::string> inflateRaw(const char *data, size_t size, uint64_t expectedSize)
{
  std::string output(static_cast<size_t>(expectedSize), '\0');
  z_stream stream = {};
  if (inflateInit2(&stream, -MAX_WBITS) != Z_OK) {
    return std::nullopt;
  }
  stream.next_in = reinterpret_cast<Bytef *>(const_cast<char *>(data)); // zlib API is not const
  stream.avail_in = static_cast<uInt>(size);
  stream.next_out = reinterpret_cast<Bytef *>(output.data());
  stream.avail_out = static_cast<uInt>(output.size());
  const int result = inflate(&stream, Z_FINISH);
  const uint64_t produced = stream.total_out;
  inflateEnd(&stream);
  if (result != Z_STREAM_END || produced != expectedSize) {
    return std::nullopt;
  }
  return output;
}

} // namespace

std::optional<ZipReader> ZipReader::fromFile(const std::string &path, uint64_t maxEntrySize)
{
  std::ifstream file(path, std::ios::in | std::ios::binary);
  if (!file) {
    return std::nullopt;
  }
  std::string bytes((std::istreambuf_iterator<char>(file)), std::istreambuf_iterator<char>());
  return fromBytes(std::move(bytes), maxEntrySize);
}

std::optional<ZipReader> ZipReader::fromBytes(std::string bytes, uint64_t maxEntrySize)
{
  ZipReader reader(std::move(bytes), maxEntrySize);
  if (!reader.readCentralDirectory()) {
    return std::nullopt;
  }
  return reader;
}

bool ZipReader::readCentralDirectory()
{
  if (bytes_.size() < kEndOfCentralDirectorySize) {
    return false;
  }
  const size_t searchStart = bytes_.size() > kEndOfCentralDirectorySize + kMaxCommentSize
    ? bytes_.size() - kEndOfCentralDirectorySize - kMaxCommentSize
    : 0;
  std::optional<size_t> eocd;
  for (size_t pos = bytes_.size() - kEndOfCentralDirectorySize + 1; pos-- > searchStart;) {
    if (read32(bytes_, pos) == kEndOfCentralDirectorySignature) {
      eocd = pos;
      break;
    }
  }
  if (!eocd.has_value()) {
    return false;
  }
  const uint16_t entryCount = read16(bytes_, *eocd + 10);
  const uint32_t directorySize = read32(bytes_, *eocd + 12);
  const uint32_t directoryOffset = read32(bytes_, *eocd + 16);
  if (directoryOffset == kZip64Marker || static_cast<uint64_t>(directoryOffset) + directorySize > *eocd) {
    return false;
  }

  size_t pos = directoryOffset;
  entries_.reserve(entryCount);
  for (uint16_t i = 0; i < entryCount; ++i) {
    if (pos + kCentralDirectoryHeaderSize > *eocd || read32(bytes_, pos) != kCentralDirectorySignature) {
      return false;
    }
    Entry entry;
    entry.flags = read16(bytes_, pos + 8);
    entry.method = read16(bytes_, pos + 10);
    entry.crc32 = read32(bytes_, pos + 16);
    const uint32_t compressedSize = read32(bytes_, pos + 20);
    const uint32_t uncompressedSize = read32(bytes_, pos + 24);
    const uint16_t nameLength = read16(bytes_, pos + 28);
    const uint16_t extraLength = read16(bytes_, pos + 30);
    const uint16_t commentLength = read16(bytes_, pos + 32);
    const uint32_t localHeaderOffset = read32(bytes_, pos + 42);
    if (compressedSize == kZip64Marker || uncompressedSize == kZip64Marker || localHeaderOffset == kZip64Marker) {
      return false;
    }
    const size_t next = pos + kCentralDirectoryHeaderSize + nameLength + extraLength + commentLength;
    if (next > *eocd) {
      return false;
    }
    entry.name = bytes_.substr(pos + kCentralDirectoryHeaderSize, nameLength);
    entry.compressedSize = compressedSize;
    entry.uncompressedSize = uncompressedSize;
    entry.localHeaderOffset = localHeaderOffset;
    entries_.push_back(std::move(entry));
    pos = next;
  }
  return true;
}

std::optional<std::string> ZipReader::extract(const Entry &entry) const
{
  if ((entry.flags & kFlagEncrypted) != 0 || entry.uncompressedSize > maxEntrySize_) {
    return std::nullopt;
  }
  const uint64_t header = entry.localHeaderOffset;
  if (header + kLocalHeaderSize > bytes_.size() || read32(bytes_, header) != kLocalHeaderSignature) {
    return std::nullopt;
  }
  const uint64_t dataOffset = header + kLocalHeaderSize + read16(bytes_, header + 26) + read16(bytes_, header + 28);
  if (dataOffset + entry.compressedSize > bytes_.size()) {
    return std::nullopt;
  }
  const char *data = bytes_.data() + dataOffset;

  std::optional<std::string> contents;
  if (entry.method == kMethodStored) {
    if (entry.compressedSize != entry.uncompressedSize) {
      return std::nullopt;
    }
    contents = std::string(data, static_cast<size_t>(entry.compressedSize));
  } else if (entry.method == kMethodDeflated) {
    contents = inflateRaw(data, static_cast<size_t>(entry.compressedSize), entry.uncompressedSize);
  }
  if (!contents.has_value()) {
    return std::nullopt;
  }
  const auto crc = ::crc32(0L, reinterpret_cast<const Bytef *>(contents->data()), static_cast<uInt>(contents->size()));
  if (crc != entry.crc32) {
    return std::nullopt;
  }
  return contents;
}

} // namespace diamond::zip
