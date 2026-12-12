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

#include <string>
#include <vector>

#include <diamond/foundation/ResourceInfo_generated.h>
#include <diamond/foundation/types.h>

namespace diamond::image {
struct ImageInfo final {
  engine::Float width = 0;
  engine::Float height = 0;
  engine::ImageFormat format = engine::ImageFormat::INVALID;
};

/// Retrieves the Image Info from a compressed data format such as PNG, JPEG,
/// etc. Use the content type header as a hint if possible to know what is the
/// format of the data.
ImageInfo imageInfoFromData(
    const unsigned char* bytes,
    const size_t size,
    const std::string& contentTypeHeader = "");

/// Retrieves the Image Info from a compressed Image file such as PNG, JPEG,
/// etc.
ImageInfo imageInfoFromFile(const std::string& filePath);

bool isImageInfoValid(const ImageInfo& info);

/// Generate a random name for an image that comes from an external process like
/// a decode patch or network request and append the appropriate extension based
/// on the image format.
std::string generateUniqueImageNameWithFormat(const engine::ImageFormat format);

/// Returns the format type from the data header.
/// The pointer can be only to the header or the whole file content, if its for
/// the header it must has at least a size of 8.
engine::ImageFormat formatFromData(const uint8_t* bytes, const size_t size);

struct PixelData final {
  std::vector<uint8_t> data = {};
  unsigned int width = 0;
  unsigned int height = 0;
  unsigned int channels = 0;
  engine::ImageFormat format = engine::ImageFormat::INVALID;
};

bool isPixelDataValid(const PixelData& pixelData);

PixelData pixelDataFromFile(const std::string& filePath);

PixelData pixelDataFromData(const std::vector<uint8_t>& data);

PixelData resizeImagePixelData(
    const PixelData& pixelData,
    const engine::FloatVec2 size);

bool writePixelDataToDisk(
    const PixelData& data,
    const std::string& fileName,
    const engine::ImageFormat format = engine::ImageFormat::PNG,
    const engine::Float quality = 0.7);

std::vector<uint8_t> compressedPixelData(
    const PixelData& data,
    const engine::ImageFormat format = engine::ImageFormat::PNG,
    const engine::Float quality = 0.7);
} // end namespace diamond::image
