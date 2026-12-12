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

#include "RGBAPixelBuffer.h"

#include <utility>

namespace diamond::media {
RGBAPixelBuffer::RGBAPixelBuffer(
    std::unique_ptr<diamond::media::Buffer> rgbaBuffer,
    diamond::media::ImageMetadata imageMetadata,
    diamond::media::PresentationTime presentationTime)
    : rgbaBuffer_(std::move(rgbaBuffer)),
      imageMetadata_(std::move(imageMetadata)),
      presentationTime_(presentationTime) {}

[[nodiscard]] diamond::media::PixelBufferFormat
RGBAPixelBuffer::getBufferFormat() const {
  return diamond::media::PixelBufferFormat::BGRA;
}

[[nodiscard]] const diamond::media::ImageMetadata&
RGBAPixelBuffer::getImageMetadata() const {
  return imageMetadata_;
}

[[nodiscard]] diamond::media::PresentationTime RGBAPixelBuffer::getPresentationTime()
    const {
  return presentationTime_;
}

[[nodiscard]] const uint8_t* RGBAPixelBuffer::getBaseAddressOfComponent(
    YUVComponent component) const {
  if (component == YUVComponent::BGRA) {
    return rgbaBuffer_ ? rgbaBuffer_->getData() : nullptr;
  }
  return nullptr;
}

[[nodiscard]] size_t RGBAPixelBuffer::getComponentBufferSize(
    YUVComponent component) const {
  if (component == YUVComponent::BGRA) {
    return rgbaBuffer_ ? rgbaBuffer_->getSize() : 0;
  }
  return 0;
}

[[nodiscard]] size_t RGBAPixelBuffer::getComponentBufferStride(
    YUVComponent component) const {
  if (component == YUVComponent::BGRA) {
    return imageMetadata_.width * 4;
  }
  return 0;
}
} // namespace diamond::media
