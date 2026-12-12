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

#include "unzip_utils.h"

#include <algorithm>
#include <fstream>
#include <iterator>

#include "ZipReader.h"

namespace diamond::zip {
constexpr uint64_t kZipFileLimit = 500 * 1024 * 1024;

namespace fs = std::filesystem;

static bool _pathHasPrefix(
    const std::filesystem::path& path,
    const std::filesystem::path& prefix) {
  auto pair =
      std::mismatch(path.begin(), path.end(), prefix.begin(), prefix.end());
  return pair.second == prefix.end();
}

static std::string _stringFromIOBuf(const folly::IOBuf& data) {
  std::string bytes;
  bytes.reserve(data.computeChainDataLength());
  for (const auto range : data) {
    bytes.append(reinterpret_cast<const char*>(range.data()), range.size());
  }
  return bytes;
}

static bool _extractToPath(
    const ZipReader& reader,
    const std::string& targetDir,
    const FileOptions& opts) noexcept {
  try {
    const auto basePath = fs::path(targetDir);
    if (!fs::exists(basePath) && opts.createTargetDirectory) {
      if (!fs::create_directory(basePath)) {
        // error creating directory.
        return false;
      }
    } else if (!fs::exists(basePath) && !opts.createTargetDirectory) {
      return false;
    }

    for (const auto& entry : reader.entries()) {
      fs::path tmpPath = entry.name;
      // If the option to replace the first dir level is on
      // We needs to remove the first path.
      if (opts.replaceFirstDirectoryLevel &&
          std::distance(tmpPath.begin(), tmpPath.end()) >= 2) {
        tmpPath = tmpPath.lexically_relative(*tmpPath.begin());
      }

      const auto filePath = (basePath / tmpPath).lexically_normal();

      if (!_pathHasPrefix(filePath, basePath)) {
        // This means the path is trying to write outside the specified target
        // dir.
        return false;
      }

      // If tmpPath has a directory.
      // We check this on tmpPath intentionally and not on filePath
      // filePath would always have a directory as is the full target path.
      // we do that to avoid checking always the base directory path existence.
      if (tmpPath.has_parent_path()) {
        if (!std::filesystem::exists(filePath.parent_path())) {
          std::error_code errc;
          fs::create_directories(filePath.parent_path(), errc);
          if (errc) {
            // System error creating the directories.
            return false;
          }
        }
      }

      if (entry.isDirectory()) {
        continue;
      }

      if (fs::exists(filePath) && !opts.overwriteFiles) {
        continue;
      } else if (fs::exists(filePath) && opts.overwriteFiles) {
        fs::remove(filePath);
      }

      const auto contents = reader.extract(entry);
      if (!contents.has_value()) {
        return false;
      }

      std::ofstream fw(
          filePath.generic_string(),
          std::ios::out | std::ios::binary | std::ios::trunc);

      if (!fw) {
        // We couldn't open the file for writing so we should return as an
        // error.
        return false;
      }

      fw.write(contents->data(), static_cast<std::streamsize>(contents->size()));
    }
  } catch (const fs::filesystem_error&) {
    return false;
  }
  return true;
}

static std::unordered_map<std::string, std::string> _extractToMap(
    const ZipReader& reader) noexcept {
  std::unordered_map<std::string, std::string> bufferMap;
  for (const auto& entry : reader.entries()) {
    auto contents = reader.extract(entry);
    if (!contents.has_value()) {
      return {};
    }
    bufferMap[entry.name] = std::move(*contents);
  }
  return bufferMap;
}

bool extractToPath(
    const std::string& zipFile,
    const std::string& targetDir,
    const FileOptions& opts) noexcept {
  if (!fs::exists(zipFile)) {
    return false;
  }
  const auto reader = ZipReader::fromFile(zipFile, kZipFileLimit);
  return reader.has_value() && _extractToPath(*reader, targetDir, opts);
}

bool extractToPath(
    folly::IOBuf data,
    const std::string& targetDir,
    const FileOptions& opts) noexcept {
  const auto reader =
      ZipReader::fromBytes(_stringFromIOBuf(data), kZipFileLimit);
  return reader.has_value() && _extractToPath(*reader, targetDir, opts);
}

std::unordered_map<std::string, std::string> extractToMap(
    const std::string& zipFile) noexcept {
  const auto reader = ZipReader::fromFile(zipFile, kZipFileLimit);
  return reader.has_value() ? _extractToMap(*reader)
                            : std::unordered_map<std::string, std::string>{};
}

std::unordered_map<std::string, std::string> extractToMap(
    folly::IOBuf data) noexcept {
  const auto reader =
      ZipReader::fromBytes(_stringFromIOBuf(data), kZipFileLimit);
  return reader.has_value() ? _extractToMap(*reader)
                            : std::unordered_map<std::string, std::string>{};
}
} // namespace diamond::zip
