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

#include <diamond/MediaCore/PixelBuffer.h>
#include <diamond/MediaCore/BufferPool.h>

namespace diamond::media {
class RGBAPixelBuffer final : public diamond::media::IPixelBuffer {
 public:
  RGBAPixelBuffer(
      std::unique_ptr<diamond::media::Buffer> rgbaBuffer,
      diamond::media::ImageMetadata imageMetadata,
      diamond::media::PresentationTime presentationTime);

  [[nodiscard]] diamond::media::PixelBufferFormat getBufferFormat()
      const override;
  [[nodiscard]] const diamond::media::ImageMetadata& getImageMetadata()
      const override;
  [[nodiscard]] diamond::media::PresentationTime getPresentationTime() const override;
  [[nodiscard]] const uint8_t* getBaseAddressOfComponent(
      YUVComponent component) const override;
  [[nodiscard]] size_t getComponentBufferSize(
      YUVComponent component) const override;
  [[nodiscard]] size_t getComponentBufferStride(
      YUVComponent component) const override;

 private:
  std::unique_ptr<diamond::media::Buffer> rgbaBuffer_;
  const diamond::media::ImageMetadata imageMetadata_;
  const diamond::media::PresentationTime presentationTime_;
};
} // namespace diamond::media
