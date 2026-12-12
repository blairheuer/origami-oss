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

#import <CoreImage/CoreImage.h>
#import <CoreVideo/CoreVideo.h>

#include <diamond/foundation/types.h>
#include <folly/memory/not_null.h>

#include "VideoBuffImage.h"

#include <diamond/MediaCore/DRPixelBuffer.h>
#include <diamond/MediaCore/BufferPool.h>

namespace diamond::media {
VideoBuffImage::VideoBuffImage(CIContext* ctx)
    : context_(ctx),
      bufferPool_(diamond::media::BufferPool::createBufferPool()) {}

void VideoBuffImage::updatePixelBuffer(
    CMSampleBufferRef sampleBuffer,
    const bool needsMirroring,
    const NSInteger frame,
    const diamond::engine::CameraType camera) {
  CVImageBufferRef pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer);
  if (!pixelBuffer) {
    return;
  }

  CMTime presentationTime =
      CMSampleBufferGetPresentationTimeStamp(sampleBuffer);
  updatePixelBuffer(
      pixelBuffer, needsMirroring, frame, camera, 0, presentationTime);
}

void VideoBuffImage::updatePixelBuffer(
    CVImageBufferRef pixelBuffer,
    const bool needsMirroring,
    const NSInteger frame,
    const engine::CameraType camera,
    int rotation,
    CMTime presentationTime) {
  CIImage* ciImage = [CIImage imageWithCVPixelBuffer:pixelBuffer];
  if (needsMirroring) {
    ciImage =
        [ciImage imageByApplyingTransform:CGAffineTransformMakeScale(-1, 1)];
  }
  if (rotation == 90) {
    // ARKit delivers frames in landscape-left (sensor native orientation) by
    // default, so we need to rotate 90° clockwise to match portrait display.
    ciImage =
        [ciImage imageByApplyingOrientation:kCGImagePropertyOrientationRight];
  }

  std::lock_guard<decltype(imageLock_)> lock(imageLock_);
  coreImage_ = ciImage;
  pixelBuffer_ = std::make_shared<DRPixelBuffer>(
      static_cast<diamond::engine::Integer>(frame),
      camera,
      pixelBuffer,
      presentationTime,
      bufferPool_,
      needsMirroring,
      rotation);
}

void VideoBuffImage::swapImage(const VideoBuffImage& img) {
  std::lock_guard<decltype(imageLock_)> lock(imageLock_);
  coreImage_ = img.coreImage();
  pixelBuffer_ = img.pixelBuffer();
}

void VideoBuffImage::clear() {
  std::lock_guard<decltype(imageLock_)> lock(imageLock_);
  bufferPool_->drainUnclaimedBuffers();
  pixelBuffer_ = nullptr;
  coreImage_ = nil;
}

CIImage* VideoBuffImage::coreImage() const {
  std::lock_guard<decltype(imageLock_)> lock(imageLock_);
  return coreImage_;
}

CGImageRef VideoBuffImage::CGImage() const CF_RETURNS_RETAINED {
  std::lock_guard<decltype(imageLock_)> lock(imageLock_);
  return [context_ createCGImage:coreImage_ fromRect:[coreImage_ extent]];
}

std::shared_ptr<DRPixelBuffer> VideoBuffImage::pixelBuffer() const {
  std::lock_guard<decltype(imageLock_)> lock(imageLock_);
  return pixelBuffer_;
}
} // namespace diamond::media
