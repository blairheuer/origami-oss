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

#include <mutex>

#include <CoreMedia/CoreMedia.h>

#include <diamond/foundation/media_capture_generated.h>

@class CIImage;
@class CIContext;

namespace diamond::media {
class BufferPool;
class DRPixelBuffer;

class VideoBuffImage final {
 public:
  explicit VideoBuffImage(CIContext* ctx);

  void updatePixelBuffer(
      CMSampleBufferRef sampleBuffer,
      const bool needsMirroring,
      const NSInteger frame,
      const engine::CameraType camera);

  void updatePixelBuffer(
      CVImageBufferRef pixelBuffer,
      const bool needsMirroring,
      const NSInteger frame,
      const engine::CameraType camera,
      int rotation,
      CMTime presentationTime);

  void swapImage(const VideoBuffImage&);
  void clear();
  CIImage* coreImage() const;
  CGImageRef CGImage() const CF_RETURNS_RETAINED;
  std::shared_ptr<DRPixelBuffer> pixelBuffer() const;

 private:
  mutable std::mutex imageLock_;
  CIImage* coreImage_;
  CIContext* context_;
  std::shared_ptr<diamond::media::BufferPool> bufferPool_;
  std::shared_ptr<DRPixelBuffer> pixelBuffer_;
};
} // end namespace diamond::media
