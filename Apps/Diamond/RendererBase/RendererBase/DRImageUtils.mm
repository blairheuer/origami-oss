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

#import "DRImageUtils.h"

#if TARGET_OS_IPHONE
#import <UIKit/UIKit.h>
#endif

#import <diamond/MediaCore/RGBAPixelBuffer.h>
#import <diamond/MediaCore/PixelBuffer.h>

namespace diamond::renderer {
static diamond::media::ImageMetadata _imageMetadataFromCGImageRef(CGImageRef cgImage)
{
  diamond::media::ImageMetadata imageMetadata;
  imageMetadata.width = static_cast<int>(CGImageGetWidth(cgImage));
  imageMetadata.height = static_cast<int>(CGImageGetHeight(cgImage));
  imageMetadata.rotation = 0;
  imageMetadata.flipVertically = true;
  imageMetadata.fieldOfViewRadians = diamond::media::kDefaultFieldOfViewRadians;
  return imageMetadata;
}

std::shared_ptr<diamond::media::RGBAPixelBuffer>
RGBAPixelBufferFromDRImage(DRImage *image,
                           const bool needsMirroring,
                           diamond::media::PresentationTime presentationTime,
                           std::shared_ptr<diamond::media::BufferPool> bufferPool)
{
  auto imageMetadata = _imageMetadataFromCGImageRef(image.CGImage);

  // Draw the image pixels onto the rgba buffer.
  const CGImageRef cgImage = image.CGImage;
  const auto w = CGImageGetWidth(cgImage);
  const auto h = CGImageGetWidth(cgImage);
  const CGSize frameSize = CGSizeMake(static_cast<CGFloat>(w), static_cast<CGFloat>(h));

  auto rgbaBuffer = bufferPool->getUniqueBuffer(imageMetadata.width * imageMetadata.height * 4);

  // clear any garbage we might have in the buffer.
  memset(rgbaBuffer->getData(), 0, imageMetadata.width * imageMetadata.height * 4);
  CGColorSpaceRef rgbColorSpace = CGColorSpaceCreateDeviceRGB();
  CGContextRef context = CGBitmapContextCreate(
    rgbaBuffer->getData(), w, h, 8, w * 4, rgbColorSpace, (CGBitmapInfo)kCGImageAlphaPremultipliedLast);
  CGContextDrawImage(context, CGRectMake(0, 0, frameSize.width, frameSize.height), cgImage);
  CGColorSpaceRelease(rgbColorSpace);
  CGContextRelease(context);

  return std::make_shared<diamond::media::RGBAPixelBuffer>(
    std::move(rgbaBuffer), std::move(imageMetadata), presentationTime);
}
} // namespace diamond::renderer
