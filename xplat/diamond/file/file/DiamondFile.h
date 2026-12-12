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

#include <diamond/core/url.h>
#include <memory>
#include <optional>

#include "file_utils.h"

namespace diamond::file {

/// This class creates handles the unzipping (if needed) of an origami file
/// And creates the serialized representation that is required by the
/// EngineBridge to load.
class DiamondFile {
  /// To prevent using the default constructor. The preferred initialization is
  /// through the static method
  class PrivateKey;

 public:
  enum class FileType {
    Invalid,
    Origami,
    Diamond,
  };

  /// Create a DiamondFile by passing the fileURL of the .diamond or .origami
  /// file And the temporary folder on the file system in case we need to unzip
  /// to that location.
  static std::unique_ptr<DiamondFile> create(
      diamond::url fileURL,
      diamond::url tempFolderURL);

  /// Do not use this constructor. Use the static method create.
  DiamondFile(PrivateKey, diamond::url fileURL, diamond::url tempURL);

  /// If the original url is from a .origami file then unzipping to a temporary
  /// folder was necessary.
  bool hasTemporaryFolder() const;

  /// The true url of the diamond file. If the original url was already .diamond
  /// it returns that one If the original url is an origami file then it returns
  /// the unzipped .diamond path.
  const url& url() const;

  /// Returns the serialized format as:
  ///
  /// {
  /// "graph" : <the graph serialized as flatbuffers>
  /// "resources/blah" : <path to the resource on disk>
  /// }
  ///
  /// Which is what the EngineBridge requires to load.
  const Serialized& serialized() const;

  /// Meant to be only used by the static initializer, to check if the diamond
  /// file is valid.
  bool isValid(PrivateKey) const;

 private:
  diamond::url fileURL_; // The original file url
  std::optional<diamond::url> tempURL_{
      std::nullopt}; // The unzipped file url (if needed)
  FileType fileType_;
  mutable Serialized serialized_; // This is a cacheable/lazy-loading property.
  bool isValid_;

#pragma mark - Private Methods

  /// Unzips the fileURL into the designated location by tempURL
  void unzip();
};

} // namespace diamond::file
