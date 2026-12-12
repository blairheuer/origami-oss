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

#include "file_utils.h"

#include <filesystem>
#include <fstream>
#include <sstream>

#include <diamond/DEReport/DEReport.h>
#include <diamond/uuid/uuid.h>

namespace diamond::file {

std::optional<diamond::url> randomDiamondURLWithPath(const diamond::url& path) {
  if (!path.isFileURL()) {
    return std::nullopt;
  }

  std::string randomPath = diamond::uuid::generate();
  return path.urlByAppendingPathComponent(randomPath + ".diamond");
}

std::vector<uint8_t> loadFileToVector(const diamond::url& file) {
  // return empty if it's not a path url.
  if (!file.isFileURL()) {
    DEReportWarning("url is not a valid file path (%s)", file.path().c_str());
    return {};
  }

  std::ifstream instream(file.path(), std::ios::in | std::ios::binary);
  if (!instream) {
    DEReportWarning("Unable to open file %s for reading", file.path().c_str());
    // Return empty if the file cannot be open.
    return {};
  }
  std::vector<uint8_t> data(
      (std::istreambuf_iterator<char>(instream)),
      std::istreambuf_iterator<char>());
  return data;
}

Serialized serializedFromDiamondFile(const diamond::url& diamondFile) {
  namespace fs = std::filesystem;

  // return empty if it's not a path url.
  if (!diamondFile.isFileURL()) {
    return {};
  }

  folly::F14FastMap<std::string, std::vector<uint8_t>> serializedMap;

  const fs::path rootPath = diamondFile.path();

  for (auto& p : fs::recursive_directory_iterator(rootPath)) {
    // Ignore directories.
    if (!fs::is_directory(p.path())) {
      const auto key = p.path().lexically_relative(rootPath).string();
      if (key == "graph") {
        serializedMap[key] =
            loadFileToVector(diamond::url(std::nullopt, p.path()));
      } else {
        const auto filePath = p.path().string();
        serializedMap[key] =
            std::vector<uint8_t>(filePath.begin(), filePath.end());
      }
    }
  }

  return serializedMap;
}

} // namespace diamond::file
