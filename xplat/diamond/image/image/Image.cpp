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

#include "Image.h"

namespace diamond::image {
#pragma mark - Initializers

Image::Image(
    std::shared_ptr<const engine::ImageResource> imageResource,
    const diamond::engine::ID resourceID,
    const std::optional<engine::FloatVec2> size) {
  resourceID_ = resourceID;
  hasChanges_ = false;
  if (resourceID == DIdentifierInvalid || !imageResource) {
    return;
  }
  auto imageFile = imageResource->file();

  // If we have the data in memory use it to load the pixelData.
  // otherwise try to load it from disk.
  if (!imageFile->data.empty()) {
    pixelData_ = pixelDataFromData(imageFile->data);
  } else {
    pixelData_ = pixelDataFromFile(imageFile->cacheFileName);
  }

  // We need to resize the image if a size has set.
  if (size.has_value()) {
    pixelData_ = resizeImagePixelData(pixelData_, size.value());
    resourceID_ = DIdentifierCreate(); // needs a new identifier.
  }
  imageResource_ = imageResource;
}

Image::Image(
    const std::vector<uint8_t>& data,
    const std::optional<engine::FloatVec2> size) {
  pixelData_ = pixelDataFromData(data);
  if (size.has_value()) {
    pixelData_ = resizeImagePixelData(pixelData_, size.value());
  }
  hasChanges_ = false;
}

Image::Image(
    const std::string& filePath,
    const std::optional<engine::FloatVec2> size) {
  pixelData_ = pixelDataFromFile(filePath);
  if (size.has_value()) {
    pixelData_ = resizeImagePixelData(pixelData_, size.value());
  }
  hasChanges_ = false;
}

Image::Image(
    const void* ptr,
    const unsigned int width,
    const unsigned int height,
    const PixelFormat fmt,
    const std::optional<engine::FloatVec2> size) {
  size_t dataSize = (width * height * 4); // 4 bytes per pixel (RGBA)
  const uint8_t* pixelPtr = (const uint8_t*)ptr;
  pixelData_.data = std::vector<uint8_t>(pixelPtr, pixelPtr + dataSize);
  pixelData_.width = width;
  pixelData_.height = height;
  pixelData_.channels = 4;
  if (size.has_value()) {
    pixelData_ = resizeImagePixelData(pixelData_, size.value());
  }
  hasChanges_ = false;
}

Image::Image(const engine::FloatVec2 size, const engine::irgba defaultColor) {
  pixelData_.width = std::trunc(size.x);
  pixelData_.height = std::trunc(size.y);
  auto length = pixelData_.width * pixelData_.height * 4;
  pixelData_.data.resize(length, 0);
  if (defaultColor != engine::irgba(0)) {
    // fill the data with the color.
    for (int i = 0; i < length; i += 4) {
      pixelData_.data[i] = defaultColor.r;
      pixelData_.data[i + 1] = defaultColor.g;
      pixelData_.data[i + 2] = defaultColor.b;
      pixelData_.data[i + 3] = defaultColor.a;
    }
  }
  hasChanges_ = false;
}

Image::Image(
    const std::shared_ptr<Image>& image,
    const std::optional<engine::FloatVec2> size) {
  if (size.has_value()) {
    pixelData_ = resizeImagePixelData(image->pixelData_, size.value());
  } else {
    pixelData_ = image->pixelData_;
  }
  hasChanges_ = false;
}

Image::~Image() {
  pixelData_.data.resize(0);
}

#pragma mark - Properties (const)

const ImageInfo Image::imageInfo() const {
  return {
      .width = static_cast<engine::Float>(pixelData_.width),
      .height = static_cast<engine::Float>(pixelData_.height),
      .format = pixelData_.format};
}

unsigned int Image::width() const {
  return pixelData_.width;
}

unsigned int Image::height() const {
  return pixelData_.height;
}

const void* Image::data() const {
  return pixelData_.data.data();
}

unsigned int Image::pixelCount() const {
  return width() * height();
}

size_t Image::dataSize() const {
  // since we currently only support RGBA8 format each pixel size is 4 bytes.
  return pixelCount() * 4;
}

PixelFormat Image::pixelFormat() const {
  return PixelFormat::RGBA8;
}

const engine::irgba Image::getPixel(const unsigned int x, const unsigned int y)
    const {
  if (checkBounds(x, y)) {
    auto position = (x + y * width()) * 4;
    return engine::irgba(
        pixelData_.data[position], // r
        pixelData_.data[position + 1], // g
        pixelData_.data[position + 2], // b
        pixelData_.data[position + 3] // a
    );
  }
  return engine::irgba(0);
}

bool Image::checkBounds(const unsigned int x, const unsigned int y) const {
  return (x <= pixelData_.width && y <= pixelData_.height);
}

std::shared_ptr<const engine::ImageResource> Image::imageResource() const {
  if (imageResource_ && !hasChanges_) {
    return imageResource_;
  } else {
    // Re-encoding HDR or EXR as PNG flattens the dynamic range the format
    // exists to carry. It is accepted here because there is no PNG-equivalent
    // encoder for them and nothing currently re-encodes an HDRI -- image-based
    // lighting reads the decoded pixels and never round-trips through this
    // path. It would become lossy the moment something did.
    auto format = pixelData_.format;
    if (format == engine::ImageFormat::INVALID ||
        format == engine::ImageFormat::RAW ||
        format == engine::ImageFormat::HDR ||
        format == engine::ImageFormat::EXR) {
      format = engine::ImageFormat::PNG;
    }

    auto vecData = compressedPixelData(pixelData_, format);
    std::string cacheName = image::generateUniqueImageNameWithFormat(format);

    imageResource_ = std::make_shared<const engine::ImageResource>(
        cacheName,
        (const unsigned char*)vecData.data(),
        (const engine::SizeType)vecData.size(),
        (engine::Float)pixelData_.width,
        (engine::Float)pixelData_.height,
        format);
    hasChanges_ = false; // At this point we can mark that we don't have more
                         // pending changes to generate an ImageResource.
  }
  return imageResource_;
}

engine::ID Image::resourceID() const {
  return resourceID_;
}

#pragma mark - Write to Disk

bool Image::write(
    const std::string& fileName,
    const engine::ImageFormat format,
    const engine::Float quality) const {
  return writePixelDataToDisk(pixelData_, fileName, format, quality);
}

#pragma mark - Mutation methods

void Image::setPixel(
    const unsigned int x,
    const unsigned int y,
    const engine::irgba color) {
  if (checkBounds(x, y)) {
    hasChanges_ = true;
    auto position = (x + y * width()) * 4;
    pixelData_.data[position] = color.r;
    pixelData_.data[position + 1] = color.g;
    pixelData_.data[position + 2] = color.b;
    pixelData_.data[position + 3] = color.a;
  }
}
} // end namespace diamond::image
