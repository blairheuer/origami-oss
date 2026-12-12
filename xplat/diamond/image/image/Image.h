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

#include <memory>
#include <optional>
#include <vector>

#include <diamond/core/didentifier.h>
#include <diamond/foundation/ImageResource.h>
#include <diamond/foundation/color_utils.h>

#include "ImageUtils.h"

namespace diamond::image {
enum class PixelFormat : uint8_t {
  RGBA8,
};

/// This class allows for simple pixel access on images created from common
/// formats such as PNG, JPEG, etc.
class Image final {
 public:
  /// Initialize from the ImageResource class from Engine. If Size is passed the
  /// Image would be resized to that size.
  explicit Image(
      std::shared_ptr<const engine::ImageResource> imageResource,
      const diamond::engine::ID resourceID,
      const std::optional<engine::FloatVec2> size = std::nullopt);

  /// Initialize from UInt8 Compressed Data (PNG, JPEG, etc. Not directly from
  /// pixel data). If Size is passed the Image would be resized to that size.
  explicit Image(
      const std::vector<uint8_t>& data,
      const std::optional<engine::FloatVec2> size = std::nullopt);

  /// Initialize from a compressed Image file  (PNG, JPEG, etc. Not directly
  /// from pixel data). If Size is passed the Image would be resized to that
  /// size.
  explicit Image(
      const std::string& filePath,
      const std::optional<engine::FloatVec2> size = std::nullopt);

  /// Initialize from pixel data. You need to pass the width and height to
  /// determine the boundaries of the data pointer and to fill the width and
  /// height properties. PixelFormat is also important to determine the size and
  /// color format of each pixel. If Size is passed the Image would be resized
  /// to that size.
  Image(
      const void* pixelData,
      const unsigned int width,
      const unsigned int height,
      const PixelFormat fmt,
      const std::optional<engine::FloatVec2> size = std::nullopt);

  /// Creates an RGBA8 Image with a Size and a specific color for all its
  /// pixels. Usually this method can be used to later fill some pixelData with
  /// setPixel or create just a solid color Image.
  explicit Image(
      const engine::FloatVec2 size,
      const engine::irgba defaultColor = engine::irgba(0));

  /// Creates a deep copy of an Image when size is unspecified, otherwise is a
  /// resized copy.
  explicit Image(
      const std::shared_ptr<Image>& image,
      const std::optional<engine::FloatVec2> size = std::nullopt);

  ~Image();

  /// Returns the Image Information like width, height and format
  const ImageInfo imageInfo() const;

  /// Returns the width of the Image in pixels.
  unsigned int width() const;

  /// Returns the height of the Image in pixels.
  unsigned int height() const;

  /// Returns the Pixeldata from the Image.
  const void* data() const;

  /// Returns the total number of pixels in the Image.
  unsigned int pixelCount() const;

  /// Returns the whole data size.
  size_t dataSize() const;

  /// Returns the Pixel Format of the raw data on the Image.
  PixelFormat pixelFormat() const;

  /// Makes sure the color coordinate is valid.
  bool checkBounds(const unsigned int x, const unsigned int y) const;

  /// Returns an ImageResource out of the Image, regardless of what initializer
  /// was used.
  std::shared_ptr<const engine::ImageResource> imageResource() const;

  /// Returns the identifier value for the image.
  engine::ID resourceID() const;

  /// Gets the pixel at the specified position as a RGBA8 color.
  /// This is the most efficient way to query a pixel when the underlying format
  /// is RGBA8. When the image is in another format a conversion would be
  /// applied making this less efficient. If position is out of bounds it will
  /// return color (0, 0, 0, 0)
  const engine::irgba getPixel(const unsigned int x, const unsigned int y)
      const;

  /// Sets a pixel color (RGBA8) at the specified position.
  void setPixel(
      const unsigned int x,
      const unsigned int y,
      const engine::irgba color);

  /// Writes the Image onto disk using the specified format.
  /// Quality is only used on some types of formats like JPG, otherwise will be
  /// ignored.
  bool write(
      const std::string& fileName,
      const engine::ImageFormat format,
      const engine::Float quality = 0.7) const;

 private:
  mutable std::shared_ptr<const engine::ImageResource> imageResource_;
  PixelData pixelData_ = {};
  engine::ID resourceID_{DIdentifierCreate()};
  mutable bool hasChanges_;
};
} // end namespace diamond::image
