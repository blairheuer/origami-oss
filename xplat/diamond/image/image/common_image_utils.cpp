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

#include <array>
#include <cstring>

#include <diamond/core/didentifier.h>
#include <diamond/foundation/ImageResource.h>
#include <diamond/utils/math.h>

#include "ImageUtils.h"

namespace diamond::image {

std::string generateUniqueImageNameWithFormat(
    const engine::ImageFormat format) {
  std::string imageName = std::to_string(DIdentifierCreate());
  switch (format) {
    case engine::ImageFormat::JPEG:
      imageName += ".jpg";
      break;
    case engine::ImageFormat::PNG:
      imageName += ".png";
      break;
    case engine::ImageFormat::GIF:
      imageName += ".gif";
      break;
    case engine::ImageFormat::WEBP:
      imageName += ".webp";
      break;
    case engine::ImageFormat::HDR:
      imageName += ".hdr";
      break;
    case engine::ImageFormat::EXR:
      imageName += ".exr";
      break;
    default:
      imageName += ".raw";
      break;
  }

  return imageName;
}

bool isImageInfoValid(const ImageInfo& info) {
  return !math::FloatIsZero(info.width) && !math::FloatIsZero(info.height) &&
      info.format != engine::ImageFormat::INVALID;
}

bool isPixelDataValid(const PixelData& pixelData) {
  return pixelData.width > 0 && pixelData.height > 0 && !pixelData.data.empty();
}

engine::ImageFormat formatFromData(const uint8_t* bytes, const size_t size) {
  // Read the first bytes of the file to determine what it is. You can
  // reference https://www.garykessler.net/library/file_sigs.html if you
  // need to add new file types.

  // bail if the data doesn't have at least 8 bytes.
  if (size < 8) {
    return engine::ImageFormat::INVALID;
  }

  switch (bytes[0]) {
    case 0x23: {
      static constexpr std::array radiance{
          0x23,
          0x3F,
          0x52,
          0x41,
          0x44,
          0x49,
          0x41,
          0x4E,
          0x43,
          0x45}; // #?RADIANCE
      static constexpr std::array rgbe{
          0x23, 0x3F, 0x52, 0x47, 0x42, 0x45}; // #?RGBE
      if ((size >= radiance.size() &&
           !std::memcmp(bytes, radiance.data(), radiance.size())) ||
          (size >= rgbe.size() &&
           !std::memcmp(bytes, rgbe.data(), rgbe.size()))) {
        return engine::ImageFormat::HDR;
      }
      break;
    }
    case 0x47: {
      static constexpr std::array gif{0x47, 0x49, 0x46}; // GIF87a or GIF89a
      if (!std::memcmp(bytes, gif.data(), 3)) {
        return engine::ImageFormat::GIF;
      }
      break;
    }
    case 0xFF: {
      static constexpr std::array jpg{0xFF, 0xD8};
      if (!std::memcmp(bytes, jpg.data(), 2)) {
        return engine::ImageFormat::JPEG;
      }
      break;
    }
    case 0x52: {
      static constexpr std::array webp{0x52, 0x49, 0x46, 0x46}; // RIFF
      if (!std::memcmp(bytes, webp.data(), 4)) {
        return engine::ImageFormat::WEBP;
      }
      break;
    }
    case 0x57: {
      static constexpr std::array webp{0x57, 0x45, 0x42, 0x50}; // WEBP
      if (!std::memcmp(bytes, webp.data(), 4)) {
        return engine::ImageFormat::WEBP;
      }
      break;
    }
    case 0x76: {
      static constexpr std::array exr{0x76, 0x2F, 0x31, 0x01};
      if (size >= exr.size() && !std::memcmp(bytes, exr.data(), exr.size())) {
        return engine::ImageFormat::EXR;
      }
      break;
    }
    case 0x89: {
      static constexpr std::array png{
          0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A}; // %PNG....
      if (!std::memcmp(bytes, png.data(), 8)) {
        return engine::ImageFormat::PNG;
      }
      break;
    }
  }

  return engine::ImageFormat::INVALID;
}

} // end namespace diamond::image
