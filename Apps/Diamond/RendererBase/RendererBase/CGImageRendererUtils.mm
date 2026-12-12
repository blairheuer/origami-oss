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

#import "CGImageRendererUtils.h"

#import <ImageIO/ImageIO.h>

#import <ImageUtils/DImageUtilWebP.h>

namespace diamond::renderer {
static CF_RETURNS_RETAINED CGImageRef __nullable _createImageFromResourceDataWithoutOrientation(
  const diamond::engine::ImageResourceData &imageResource, CGDataProviderRef _Nonnull provider)
{
  using namespace diamond::engine;

  CGImageRef image = NULL;
  switch (imageResource.format) {
    case ImageFormat::JPEG:
      image = CGImageCreateWithJPEGDataProvider(provider, NULL, YES, kCGRenderingIntentDefault);
      break;
    case ImageFormat::PNG:
      image = CGImageCreateWithPNGDataProvider(provider, NULL, YES, kCGRenderingIntentDefault);
      break;
    case ImageFormat::GIF: {
      CGImageSourceRef src = CGImageSourceCreateWithDataProvider(provider, NULL);
      if (src) {
        image = CGImageSourceCreateImageAtIndex(src, 0, NULL);
        CFRelease(src);
      }
      break;
    }
    case ImageFormat::WEBP: {
      CFDataRef imageData = CGDataProviderCopyData(provider);
      image = diamond::webpCreateImage(CFDataGetBytePtr(imageData), CFDataGetLength(imageData));
      CFRelease(imageData);
      break;
    }
    case ImageFormat::HDR:
    case ImageFormat::EXR: {
      CGImageSourceRef src = CGImageSourceCreateWithDataProvider(provider, NULL);
      if (src) {
        image = CGImageSourceCreateImageAtIndex(src, 0, NULL);
        CFRelease(src);
      }
      break;
    }
    case ImageFormat::RAW: {
      CGColorSpaceRef space = CGColorSpaceCreateDeviceRGB();
      const CGBitmapInfo bitmapInfo =
        kCGBitmapByteOrderDefault | static_cast<CGBitmapInfo>(kCGImageAlphaPremultipliedLast);
      image = CGImageCreate((size_t)imageResource.width,
                            (size_t)imageResource.height,
                            8,
                            4 * 8,
                            4 * (size_t)imageResource.width,
                            space,
                            bitmapInfo,
                            provider,
                            NULL,
                            false,
                            kCGRenderingIntentDefault);
      CGColorSpaceRelease(space);
      break;
    }
    case ImageFormat::INVALID:
    default:
      image = NULL;
      break;
  }
  return image;
}

CGImageRef __nullable CGImageCreateWithResourceData(const diamond::engine::ImageResourceData &imageResource,
                                                    NSURL *fileURL)
{
  CGDataProviderRef provider = CGDataProviderCreateWithURL((__bridge CFURLRef)fileURL);
  if (!provider) {
    // If we cannot get a data provider, but the file exists, then we cannot read it for some reason.
    // To avoid continually trying to load this, we can return a red image of the same size, so the
    // comp will not break, but should be clear if something is missing.
    if ([fileURL checkResourceIsReachableAndReturnError:nil]) {
      return diamond::cgImage::createPlaceholderForBrokenImage({imageResource.width, imageResource.height},
                                                               imageResource.scale);
    }
    return NULL;
  }
  CGImageRef image = _createImageFromResourceDataWithoutOrientation(imageResource, provider);
  if (image) {
    if (imageResource.format == diamond::engine::ImageFormat::HDR ||
        imageResource.format == diamond::engine::ImageFormat::EXR) {
      CGDataProviderRelease(provider);
      return image;
    }
    CGImagePropertyOrientation orientation = cgImage::getEXIFOrientationFromDataProvider(provider);
    CGImageRef decoded = cgImage::decodeWithOrientation(image, orientation);
    CGImageRelease(image);
    CGDataProviderRelease(provider);
    return decoded;
  }
  CGDataProviderRelease(provider);
  return NULL;
}
} // namespace diamond::renderer
