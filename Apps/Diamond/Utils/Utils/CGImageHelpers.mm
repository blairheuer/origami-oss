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

#import "CGImageHelpers.h"

#import <UniformTypeIdentifiers/UniformTypeIdentifiers.h>

namespace diamond::cgImage {
static CGAffineTransform _transformFromOrientation(CGImagePropertyOrientation orientation, size_t width, size_t height)
{
  CGAffineTransform transform = CGAffineTransformIdentity;
  switch (orientation) {
    case kCGImagePropertyOrientationDown:
    case kCGImagePropertyOrientationDownMirrored:
      transform = CGAffineTransformTranslate(transform, width, height);
      transform = CGAffineTransformRotate(transform, CGFloat(M_PI));
      break;
    case kCGImagePropertyOrientationLeft:
    case kCGImagePropertyOrientationLeftMirrored:
      transform = CGAffineTransformTranslate(transform, width, 0);
      transform = CGAffineTransformRotate(transform, CGFloat(M_PI_2));
      break;
    case kCGImagePropertyOrientationRight:
    case kCGImagePropertyOrientationRightMirrored:
      transform = CGAffineTransformTranslate(transform, 0, height);
      transform = CGAffineTransformRotate(transform, CGFloat(-M_PI_2));
      break;
    case kCGImagePropertyOrientationUp:
    case kCGImagePropertyOrientationUpMirrored:
    default:
      break;
  }

  switch (orientation) {
    case kCGImagePropertyOrientationUpMirrored:
    case kCGImagePropertyOrientationDownMirrored:
      transform = CGAffineTransformTranslate(transform, width, 0);
      transform = CGAffineTransformScale(transform, -1, 1);
      break;
    case kCGImagePropertyOrientationRightMirrored:
    case kCGImagePropertyOrientationLeftMirrored:
      transform = CGAffineTransformTranslate(transform, height, 0);
      transform = CGAffineTransformScale(transform, -1, 1);
      break;
    case kCGImagePropertyOrientationDown:
    case kCGImagePropertyOrientationLeft:
    case kCGImagePropertyOrientationUp:
    case kCGImagePropertyOrientationRight:
    default:
      break;
  }

  return transform;
}

static CGSize _imageSizeWithOrientation(CGImageRef image, CGImagePropertyOrientation orientation)
{
  size_t w = CGImageGetWidth(image);
  size_t h = CGImageGetHeight(image);

  switch (orientation) {
    case kCGImagePropertyOrientationUp:
    case kCGImagePropertyOrientationDown:
    case kCGImagePropertyOrientationUpMirrored:
    case kCGImagePropertyOrientationDownMirrored:
    default:
      return {(CGFloat)w, (CGFloat)h};
    case kCGImagePropertyOrientationLeft:
    case kCGImagePropertyOrientationRight:
    case kCGImagePropertyOrientationLeftMirrored:
    case kCGImagePropertyOrientationRightMirrored:
      return {(CGFloat)h, (CGFloat)w};
  }
}

// Decode JPEG or PNG to raw BGRA data
CGImageRef __nonnull decodeWithOrientation(CGImageRef image, CGImagePropertyOrientation orientation)
{
  CGSize changedSize = _imageSizeWithOrientation(image, orientation);
  // size is the original size, so we always pass the default orientation
  CGSize size = _imageSizeWithOrientation(image, kCGImagePropertyOrientationUp);

  size_t w = static_cast<size_t>(changedSize.width);
  size_t h = static_cast<size_t>(changedSize.height);
  // Preserve integer 16-bit images while keeping float sources on the existing
  // 8-bit path; float/HDR image handling needs its own pipeline work.
  BOOL sourceIsFloat = (CGImageGetBitmapInfo(image) & kCGBitmapFloatComponents) != 0;
  BOOL sourceHasRGBComponents = CGImageGetBitsPerPixel(image) >= 48;
  BOOL use16Bit = CGImageGetBitsPerComponent(image) == 16 && sourceHasRGBComponents && !sourceIsFloat;
  size_t bitsPerComponent = use16Bit ? 16 : 8;
  size_t bytesPerRow = (bitsPerComponent / 8) * 4 * w;
  CGColorSpaceRef originalColorspace = CGImageGetColorSpace(image);
  CGColorSpaceRef space = NULL;
  // Try to respect the original color space, but only if its RGB type
  // but if it doesn't use sRGB as fallback.
  if (originalColorspace) {
    const auto colorModel = CGColorSpaceGetModel(originalColorspace);
    if (colorModel == kCGColorSpaceModelRGB) {
      space = CGColorSpaceRetain(originalColorspace);
    }
  }
  if (space == NULL) {
    space = CGColorSpaceCreateWithName(kCGColorSpaceSRGB);
  }
  CGAffineTransform transform = _transformFromOrientation(orientation, w, h);

  BOOL hasTransparency = CGImageGetAlphaInfo(image) != kCGImageAlphaNone;

  CGBitmapInfo byteOrder = use16Bit ? kCGBitmapByteOrder16Host : kCGBitmapByteOrderDefault;
  CGBitmapInfo bitmapInfo = byteOrder | (hasTransparency ? kCGImageAlphaPremultipliedLast : kCGImageAlphaNoneSkipLast);
  CGContextRef ctx = CGBitmapContextCreate(NULL, w, h, bitsPerComponent, bytesPerRow, space, bitmapInfo);
  if (ctx == NULL && use16Bit) {
    bitsPerComponent = 8;
    bytesPerRow = 4 * w;
    byteOrder = kCGBitmapByteOrderDefault;
    bitmapInfo = byteOrder | (hasTransparency ? kCGImageAlphaPremultipliedLast : kCGImageAlphaNoneSkipLast);
    ctx = CGBitmapContextCreate(NULL, w, h, bitsPerComponent, bytesPerRow, space, bitmapInfo);
  }
  CGColorSpaceRelease(space);
  if (ctx == NULL) {
    return CGImageRetain(image);
  }
  CGContextConcatCTM(ctx, transform);

  CGContextDrawImage(ctx, (CGRect) {.size = size}, image);

  CGImageRef decodedImage = CGBitmapContextCreateImage(ctx);

  CGContextRelease(ctx);

  return decodedImage;
}

CGImagePropertyOrientation getEXIFOrientationFromDataProvider(CGDataProviderRef _Nonnull provider)
{
  CGImagePropertyOrientation orientation = kCGImagePropertyOrientationUp;

  CGImageSourceRef imageSource = CGImageSourceCreateWithDataProvider(provider, NULL);
  if (!imageSource) {
    return orientation;
  }

  CFDictionaryRef properties = CGImageSourceCopyPropertiesAtIndex(imageSource, 0, NULL);
  CFRelease(imageSource);

  CFNumberRef orientationRef = (CFNumberRef)CFDictionaryGetValue(properties, kCGImagePropertyOrientation);
  if (orientationRef != NULL) {
    orientation = static_cast<CGImagePropertyOrientation>([(__bridge NSNumber *)orientationRef unsignedIntegerValue]);
  }
  CFRelease(properties);

  return orientation;
}

CGImageRef createSolidColorImage(const CGSize size, const CGFloat scale, const std::array<CGFloat, 4> rgbColor)
{
  // Create a bitmap graphics context of the given size
  CGColorSpaceRef colorSpace = CGColorSpaceCreateDeviceRGB();
  CGContextRef context =
    CGBitmapContextCreate(NULL, size.width, size.height, 8, size.width * 4, colorSpace, kCGImageAlphaPremultipliedLast);
  CGColorSpaceRelease(colorSpace);

  CGContextSetRGBFillColor(context, rgbColor[0], rgbColor[1], rgbColor[2], rgbColor[3]);
  CGContextFillRect(context, CGRectMake(0, 0, size.width, size.height));

  // Create the image
  CGImageRef cgImage = CGBitmapContextCreateImage(context);
  CGContextRelease(context);
  return cgImage;
}

CGImageRef createPlaceholderForBrokenImage(const CGSize size, const CGFloat scale)
{
  // Fill with red
  return createSolidColorImage(size, scale, {1.0, 0.0, 0.0, 1.0});
}

CGImageRef __nullable createWithDataOutputSize(NSData *data, NSString *_Nullable type, CGSize *outSize)
{
  CGImageRef image = NULL;
  CGDataProviderRef provider = CGDataProviderCreateWithCFData((__bridge CFDataRef)data);
  if (!provider) {
    return NULL;
  }

  if ([type isEqualToString:UTTypeJPEG.identifier]) {
    image = CGImageCreateWithJPEGDataProvider(provider, NULL, YES, kCGRenderingIntentDefault);
  } else if ([type isEqualToString:UTTypePNG.identifier]) {
    image = CGImageCreateWithPNGDataProvider(provider, NULL, YES, kCGRenderingIntentDefault);
  }
  if (!image) {
    CGDataProviderRelease(provider);
    return NULL;
  }

  CGImagePropertyOrientation orientation = getEXIFOrientationFromDataProvider(provider);

  CGSize size = _imageSizeWithOrientation(image, orientation);
  if (outSize) {
    *outSize = size;
  }
  CGImageRef decoded = decodeWithOrientation(image, orientation);
  CGImageRelease(image);
  CGDataProviderRelease(provider);
  return decoded;
}
} // namespace diamond
