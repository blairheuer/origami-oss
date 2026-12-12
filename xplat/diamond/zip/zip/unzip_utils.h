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

#include <filesystem>
#include <optional>
#include <string>
#include <unordered_map>

#include <folly/io/IOBuf.h>

namespace diamond::zip {
struct FileOptions {
  bool createTargetDirectory = true;
  bool overwriteFiles = false;
  /// Zip files might be a zip of a directory, when unzipping to a path with
  /// this option you decide to either keep the original directory level (when
  /// set to false) or to replace that one with the destination path as the
  /// "root" level.
  bool replaceFirstDirectoryLevel = false;
};

/// Extracts a zip file into the specified directory.
/// - Parameters:
/// - zipFile: the path for the zip file.
/// - targetDir: the directory to put the unzipped files.
/// - opts: Specify if the directory does not exists and needs to be created and
/// also if files should be overwritten.
/// - Returns false when an error occurs, this can be either on the unzip
/// process or the file system.
bool extractToPath(
    const std::string& zipFile,
    const std::string& targetDir,
    const FileOptions& opts = {}) noexcept;

/// Extracts a zip buffer into the specified directory.
/// - Parameters:
/// - data: a buffer containing a zipped data.
/// - targetDir: the directory to put the unzipped files.
/// - opts: Specify if the directory does not exists and needs to be created and
/// also if files should be overwritten.
/// - Returns false when an error occurs, this can be either on the unzip
/// process or the file system.
bool extractToPath(
    folly::IOBuf data,
    const std::string& targetDir,
    const FileOptions& opts = {}) noexcept;

/// Extracts a zip file into a map of {file_name : data} where data is a string.
/// - Parameter zipFile: the path for the zip file.
std::unordered_map<std::string, std::string> extractToMap(
    const std::string& zipFile) noexcept;

/// Extracts a zip buffer into a map of {file_name : data} where data is a
/// string.
/// - Parameter data: a buffer containing a zipped data.
std::unordered_map<std::string, std::string> extractToMap(
    folly::IOBuf data) noexcept;
} // namespace diamond::zip
