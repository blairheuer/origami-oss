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

#include "LockedPixelBuffer.h"

#include <utility>

#include "../PixelBufferConversion.h"

namespace diamond::media {

LockedPixelBuffer::LockedPixelBuffer(CVPixelBufferRef _Nonnull pixelBuffer,
                                     CVPixelBufferLockFlags lockFlags,
                                     ImageMetadata imageMetadata,
                                     CMTime presentationTime,
                                     std::shared_ptr<BufferPool> bufferPool,
                                     bool wantChromaData)
  : pixelBuffer_(pixelBuffer)
  , lockFlags_(lockFlags)
  , imageMetadata_(std::move(imageMetadata))
  , presentationTime_(PresentationTime::fromSeconds(CMTimeGetSeconds(presentationTime)))
  , bufferPool_(std::move(bufferPool))
{
  CVPixelBufferRetain(pixelBuffer_);
  CVPixelBufferLockBaseAddress(pixelBuffer_, lockFlags_);
  switch (CVPixelBufferGetPixelFormatType(pixelBuffer_)) {
    case kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange:
    case kCVPixelFormatType_420YpCbCr8BiPlanarFullRange:
      setUpBiPlanar420(wantChromaData);
      break;
    case kCVPixelFormatType_422YpCbCr8:
    case kCVPixelFormatType_422YpCbCr8_yuvs:
      setUpPacked422();
      break;
    case kCVPixelFormatType_32BGRA:
      setUpBGRA();
      break;
    default:
      break;
  }
}

LockedPixelBuffer::~LockedPixelBuffer()
{
  CVPixelBufferUnlockBaseAddress(pixelBuffer_, lockFlags_);
  CVPixelBufferRelease(pixelBuffer_);
}

void LockedPixelBuffer::allocatePlane(Plane &plane, size_t stride, size_t rows)
{
  plane.stride = stride;
  plane.size = stride * rows;
  plane.storage = bufferPool_->getUniqueBuffer(plane.size);
  plane.data = plane.storage->getData();
}

void LockedPixelBuffer::setUpBiPlanar420(bool wantChromaData)
{
  format_ = PixelBufferFormat::I420;
  y_.data = static_cast<const uint8_t *>(CVPixelBufferGetBaseAddressOfPlane(pixelBuffer_, 0));
  y_.stride = CVPixelBufferGetBytesPerRowOfPlane(pixelBuffer_, 0);
  y_.size = y_.stride * CVPixelBufferGetHeightOfPlane(pixelBuffer_, 0);
  if (!wantChromaData) {
    return;
  }
  const size_t uvStride = CVPixelBufferGetBytesPerRowOfPlane(pixelBuffer_, 1);
  const size_t chromaWidth = CVPixelBufferGetWidthOfPlane(pixelBuffer_, 1);
  const size_t chromaHeight = CVPixelBufferGetHeightOfPlane(pixelBuffer_, 1);
  const size_t planeStride = (uvStride + 1) / 2;
  allocatePlane(u_, planeStride, chromaHeight);
  allocatePlane(v_, planeStride, chromaHeight);
  splitUVPlane(static_cast<const uint8_t *>(CVPixelBufferGetBaseAddressOfPlane(pixelBuffer_, 1)),
               uvStride,
               u_.storage->getData(),
               u_.stride,
               v_.storage->getData(),
               v_.stride,
               chromaWidth,
               chromaHeight);
}

void LockedPixelBuffer::setUpPacked422()
{
  format_ = PixelBufferFormat::I420;
  const size_t width = CVPixelBufferGetWidth(pixelBuffer_);
  const size_t height = CVPixelBufferGetHeight(pixelBuffer_);
  if (width == 0 || height == 0) {
    return;
  }
  allocatePlane(y_, width, height);
  allocatePlane(u_, (width + 1) / 2, (height + 1) / 2);
  allocatePlane(v_, (width + 1) / 2, (height + 1) / 2);
  const Packed422Order order = CVPixelBufferGetPixelFormatType(pixelBuffer_) == kCVPixelFormatType_422YpCbCr8
    ? Packed422Order::UYVY
    : Packed422Order::YUY2;
  packed422ToI420(static_cast<const uint8_t *>(CVPixelBufferGetBaseAddress(pixelBuffer_)),
                  CVPixelBufferGetBytesPerRow(pixelBuffer_),
                  order,
                  y_.storage->getData(),
                  y_.stride,
                  u_.storage->getData(),
                  u_.stride,
                  v_.storage->getData(),
                  v_.stride,
                  width,
                  height);
}

void LockedPixelBuffer::setUpBGRA()
{
  format_ = PixelBufferFormat::BGRA;
  bgra_.data = static_cast<const uint8_t *>(CVPixelBufferGetBaseAddress(pixelBuffer_));
  bgra_.stride = CVPixelBufferGetBytesPerRow(pixelBuffer_);
  bgra_.size = bgra_.stride * CVPixelBufferGetHeight(pixelBuffer_);
}

const LockedPixelBuffer::Plane *_Nullable LockedPixelBuffer::planeForComponent(YUVComponent component) const
{
  switch (component) {
    case YUVComponent::Y:
      return &y_;
    case YUVComponent::U:
      return &u_;
    case YUVComponent::V:
      return &v_;
    case YUVComponent::BGRA:
      return &bgra_;
  }
  return nullptr;
}

PixelBufferFormat LockedPixelBuffer::getBufferFormat() const
{
  return format_;
}

const ImageMetadata &LockedPixelBuffer::getImageMetadata() const
{
  return imageMetadata_;
}

PresentationTime LockedPixelBuffer::getPresentationTime() const
{
  return presentationTime_;
}

const uint8_t *_Nullable LockedPixelBuffer::getBaseAddressOfComponent(YUVComponent component) const
{
  const Plane *plane = planeForComponent(component);
  return plane != nullptr ? plane->data : nullptr;
}

size_t LockedPixelBuffer::getComponentBufferSize(YUVComponent component) const
{
  const Plane *plane = planeForComponent(component);
  return plane != nullptr ? plane->size : 0;
}

size_t LockedPixelBuffer::getComponentBufferStride(YUVComponent component) const
{
  const Plane *plane = planeForComponent(component);
  return plane != nullptr ? plane->stride : 0;
}

} // namespace diamond::media
