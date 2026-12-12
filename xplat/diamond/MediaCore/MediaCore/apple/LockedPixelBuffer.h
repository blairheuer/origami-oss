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

#include <CoreMedia/CMTime.h>
#include <CoreVideo/CVPixelBuffer.h>

#include "../BufferPool.h"
#include "../PixelBuffer.h"

namespace diamond::media {

/// IPixelBuffer over a CVPixelBuffer that stays locked for the object's lifetime.
/// BGRA buffers are exposed as BGRA. Bi-planar 4:2:0 and packed 4:2:2 buffers are
/// exposed as I420; their chroma is copied into separate U and V planes when
/// `wantChromaData` is set (4:2:2 always converts both).
class LockedPixelBuffer final : public IPixelBuffer {
public:
  LockedPixelBuffer(CVPixelBufferRef _Nonnull pixelBuffer,
                    CVPixelBufferLockFlags lockFlags,
                    ImageMetadata imageMetadata,
                    CMTime presentationTime,
                    std::shared_ptr<BufferPool> bufferPool,
                    bool wantChromaData = false);
  ~LockedPixelBuffer() override;

  LockedPixelBuffer(const LockedPixelBuffer &) = delete;
  LockedPixelBuffer &operator=(const LockedPixelBuffer &) = delete;

  [[nodiscard]] PixelBufferFormat getBufferFormat() const override;
  [[nodiscard]] const ImageMetadata &getImageMetadata() const override;
  [[nodiscard]] PresentationTime getPresentationTime() const override;
  [[nodiscard]] const uint8_t *_Nullable getBaseAddressOfComponent(YUVComponent component) const override;
  [[nodiscard]] size_t getComponentBufferSize(YUVComponent component) const override;
  [[nodiscard]] size_t getComponentBufferStride(YUVComponent component) const override;

private:
  struct Plane {
    const uint8_t *_Nullable data = nullptr;
    size_t stride = 0;
    size_t size = 0;
    std::unique_ptr<Buffer> storage;
  };

  void setUpBiPlanar420(bool wantChromaData);
  void setUpPacked422();
  void setUpBGRA();
  void allocatePlane(Plane &plane, size_t stride, size_t rows);
  [[nodiscard]] const Plane *_Nullable planeForComponent(YUVComponent component) const;

  CVPixelBufferRef _Nonnull pixelBuffer_;
  const CVPixelBufferLockFlags lockFlags_;
  const ImageMetadata imageMetadata_;
  const PresentationTime presentationTime_;
  const std::shared_ptr<BufferPool> bufferPool_;
  PixelBufferFormat format_ = PixelBufferFormat::I420;
  Plane y_;
  Plane u_;
  Plane v_;
  Plane bgra_;
};

} // namespace diamond::media
