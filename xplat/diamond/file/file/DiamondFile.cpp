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

#include "DiamondFile.h"

#include <diamond/zip/unzip_utils.h>

namespace diamond::file {

class DiamondFile::PrivateKey {};

std::unique_ptr<DiamondFile> DiamondFile::create(
    diamond::url fileURL,
    diamond::url tempFolderURL) {
  auto pk = DiamondFile::PrivateKey();
  auto diamondFile = std::make_unique<DiamondFile>(
      pk, std::move(fileURL), std::move(tempFolderURL));

  if (diamondFile && diamondFile->isValid(pk)) {
    return diamondFile;
  }

  return nullptr;
}

static DiamondFile::FileType fileTypeFromExtension(const std::string& ext) {
  if (ext == ".origami") {
    return DiamondFile::FileType::Origami;
  } else if (ext == ".diamond") {
    return DiamondFile::FileType::Diamond;
  }
  return DiamondFile::FileType::Invalid;
}

DiamondFile::DiamondFile(PrivateKey, diamond::url fileURL, diamond::url tempURL)
    : fileURL_(std::move(fileURL)),
      fileType_(fileTypeFromExtension(fileURL_.fileExtension())) {
  isValid_ = true;
  if (!fileURL_.isFileURL() || !tempURL.isFileURL()) {
    isValid_ = false;
    return;
  }
  switch (fileType_) {
    case FileType::Invalid:
      isValid_ = false;
      break;
    case DiamondFile::FileType::Origami:
      // Needs to unzip to a temp folder
      tempURL_ = randomDiamondURLWithPath(std::move(tempURL));
      if (tempURL_.has_value()) {
        unzip();
      } else {
        isValid_ = false;
      }
      break;
    case FileType::Diamond:
      // Nothing is needed here.
      break;
  }
}

bool DiamondFile::hasTemporaryFolder() const {
  return tempURL_.has_value();
}

const url& DiamondFile::url() const {
  if (tempURL_.has_value()) {
    return tempURL_.value();
  }
  return fileURL_;
}

const Serialized& DiamondFile::serialized() const {
  if (serialized_.empty()) {
    serialized_ = serializedFromDiamondFile(url());
  }
  return serialized_;
}

bool DiamondFile::isValid(PrivateKey) const {
  return isValid_;
}

#pragma mark - Private Methods

void DiamondFile::unzip() {
  isValid_ = zip::extractToPath(
      fileURL_.path(), tempURL_->path(), {.replaceFirstDirectoryLevel = true});
}

} // namespace diamond::file
