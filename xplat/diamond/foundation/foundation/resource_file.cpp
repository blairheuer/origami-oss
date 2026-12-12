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

#include "resource_file.h"

namespace diamond::engine {
ImageFormat imageFormatForExtension(std::string extension) {
  // Lowercase extension so we can check against other lowercase extensions.
  std::transform(
      extension.begin(), extension.end(), extension.begin(), ::tolower);

  if (extension == "jpg" || extension == "jpeg") {
    return ImageFormat::JPEG;
  } else if (extension == "png") {
    return ImageFormat::PNG;
  } else if (extension == "gif") {
    return ImageFormat::GIF;
  } else if (extension == "webp") {
    return ImageFormat::WEBP;
  } else if (extension == "hdr") {
    return ImageFormat::HDR;
  } else if (extension == "exr") {
    return ImageFormat::EXR;
  } else {
    return ImageFormat::INVALID;
  }
}

std::string extensionForImageFormat(ImageFormat format) {
  switch (format) {
    case ImageFormat::JPEG:
      return "jpg";
    case ImageFormat::PNG:
      return "png";
    case ImageFormat::GIF:
      return "gif";
    case ImageFormat::WEBP:
      return "webp";
    case ImageFormat::HDR:
      return "hdr";
    case ImageFormat::EXR:
      return "exr";
    default:
      return "";
  }
}

MediaContainer mediaContainerForExtension(std::string extension) {
  // Lowercase extension so we can check against other lowercase extensions.
  std::transform(
      extension.begin(), extension.end(), extension.begin(), ::tolower);

  if (extension == "mov") {
    return MediaContainer::MOV;
  } else if (extension == "mp4") {
    return MediaContainer::MP4;
  } else if (extension == "mp3") {
    return MediaContainer::MP3;
  } else if (extension == "aiff") {
    return MediaContainer::AIFF;
  } else if (extension == "wav") {
    return MediaContainer::WAV;
  } else if (extension == "m4a") {
    return MediaContainer::M4A;
  } else {
    return MediaContainer::INVALID;
  }
}

std::string extensionForMediaContainer(MediaContainer container) {
  switch (container) {
    case MediaContainer::MOV:
      return "mov";
    case MediaContainer::MP4:
      return "mp4";
    case MediaContainer::AIFF:
      return "aiff";
    case MediaContainer::MP3:
      return "mp3";
    case MediaContainer::WAV:
      return "wav";
    case MediaContainer::M4A:
      return "m4a";
    default:
      return "";
  }
}

std::shared_ptr<ResourceFile> ResourceFile::fromData(
    const unsigned char* dataPtr,
    const SizeType dataSize,
    std::string cacheName) {
  std::shared_ptr<ResourceFile> resourceFile = std::make_shared<ResourceFile>();
  resourceFile->type = ResourceFileType::MAIN;
  resourceFile->cacheFileName = std::move(cacheName);
  resourceFile->data = std::vector<uint8_t>(dataPtr, dataPtr + dataSize);
  resourceFile->dataSize = dataSize;
  return resourceFile;
}

std::shared_ptr<ResourceFile> ResourceFile::fromString(
    const std::string& data,
    std::string cacheName) {
  std::shared_ptr<ResourceFile> resourceFile = std::make_shared<ResourceFile>();
  resourceFile->type = ResourceFileType::MAIN;
  resourceFile->cacheFileName = std::move(cacheName);
  resourceFile->data = std::vector<uint8_t>(data.begin(), data.end());
  resourceFile->dataSize = data.length();

  return resourceFile;
}
} // namespace diamond::engine
