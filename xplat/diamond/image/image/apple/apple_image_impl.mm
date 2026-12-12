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

#if __APPLE__

#include <vector>

#import <CoreFoundation/CoreFoundation.h>
#import <CoreGraphics/CoreGraphics.h>
#import <Foundation/Foundation.h>
#import <ImageIO/ImageIO.h>
#import <UniformTypeIdentifiers/UniformTypeIdentifiers.h>

#import <TargetConditionals.h>
#if TARGET_OS_IPHONE
#import <MobileCoreServices/MobileCoreServices.h>
#endif

#import <EngineTypeAdapter/objc_interop.h>
#import <ImageUtils/DImageUtilWebP.h>
#import <diamond/foundation/ImageResource.h>
#import <diamond/foundation/resource_file.h>

#include "../ImageUtils.h"

namespace diamond::image {
static CFStringRef const kRadianceHDRTypeIdentifier = CFSTR("public.radiance");
static CFStringRef const kOpenEXRTypeIdentifier =
    CFSTR("com.ilm.openexr-image");

static bool isImageSourceType(
    CGImageSourceRef source,
    CFStringRef expectedType) {
  CFStringRef const type = CGImageSourceGetType(source);
  return type != nullptr &&
      CFStringCompare(type, expectedType, 0) == kCFCompareEqualTo;
}

static ImageInfo ImageInfoFromImageSource(CGImageSourceRef source) {
  ImageInfo info;

  CFDictionaryRef metadata =
      CGImageSourceCopyPropertiesAtIndex(source, 0, NULL);

  if (!metadata) {
    return info;
  }

  CFNumberRef wRef;
  CGFloat width = 0;
  if (CFDictionaryGetValueIfPresent(
          metadata, CFSTR("PixelWidth"), (const void**)&wRef)) {
    CFNumberGetValue(wRef, kCFNumberCGFloatType, &width);
  }

  CFNumberRef hRef;
  CGFloat height = 0;
  if (CFDictionaryGetValueIfPresent(
          metadata, CFSTR("PixelHeight"), (const void**)&hRef)) {
    CFNumberGetValue(hRef, kCFNumberCGFloatType, &height);
  }

  info.width = width;
  info.height = height;

  if (isImageSourceType(source, kRadianceHDRTypeIdentifier)) {
    info.format = engine::ImageFormat::HDR;
    CFRelease(metadata);
    return info;
  }
  if (isImageSourceType(source, kOpenEXRTypeIdentifier)) {
    info.format = engine::ImageFormat::EXR;
    CFRelease(metadata);
    return info;
  }

  // Work out format based on the specific dictionaries inside of the metadata.
  if (CFDictionaryContainsKey(metadata, kCGImagePropertyPNGDictionary)) {
    info.format = engine::ImageFormat::PNG;
  } else if (CFDictionaryContainsKey(
                 metadata, kCGImagePropertyJFIFDictionary)) {
    info.format = engine::ImageFormat::JPEG;
  } else if (CFDictionaryContainsKey(metadata, kCGImagePropertyRawDictionary)) {
    info.format = engine::ImageFormat::RAW;
  } else if (CFDictionaryContainsKey(metadata, kCGImagePropertyGIFDictionary)) {
    info.format = engine::ImageFormat::GIF;
  } else if (CFDictionaryContainsKey(
                 metadata, kCGImagePropertyWebPDictionary)) {
    info.format = engine::ImageFormat::WEBP;
  }

  CFRelease(metadata);
  return info;
}

static BOOL isWebPImage(CFDataRef imageData) {
  if (!imageData || CFDataGetLength(imageData) < 12) {
    return NO;
  }
  const UInt8* bytes = CFDataGetBytePtr(imageData);
  // "RIFF" at bytes 0-3
  // "WEBP" at bytes 8-11
  return (memcmp(bytes, "RIFF", 4) == 0) && (memcmp(bytes + 8, "WEBP", 4) == 0);
}

ImageInfo imageInfoFromData(
    const unsigned char* bytes,
    const size_t size,
    const std::string& contentTypeHeader) {
  CFDataRef data = CFDataCreate(kCFAllocatorDefault, (const UInt8*)bytes, size);

  if (!data) {
    return {};
  }

  CFStringRef keys[1];
  CFBooleanRef values[1];
  keys[0] = kCGImageSourceShouldCache;
  values[0] = kCFBooleanFalse;

  CFDictionaryRef dict = CFDictionaryCreate(
      NULL,
      (const void**)keys,
      (const void**)values,
      1,
      &kCFCopyStringDictionaryKeyCallBacks,
      &kCFTypeDictionaryValueCallBacks);

  CGImageSourceRef source = CGImageSourceCreateWithData(data, dict);
  CFRelease(dict);

  const auto isWebP = isWebPImage(data);

  CFRelease(data);

  if (!source) {
    return {};
  }

  ImageInfo info = ImageInfoFromImageSource(source);
  CFRelease(source);

  // If the metadata from CGImage doesn't contain the info, then we fall back
  // to use the Content-Type header
  if (info.format == engine::ImageFormat::INVALID) {
    if (contentTypeHeader == "image/png") {
      info.format = engine::ImageFormat::PNG;
    } else if (contentTypeHeader == "image/jpeg") {
      info.format = engine::ImageFormat::JPEG;
    } else if (contentTypeHeader == "image/gif") {
      info.format = engine::ImageFormat::GIF;
    } else if (contentTypeHeader == "image/webp" || isWebP) {
      info.format = engine::ImageFormat::WEBP;
    } else if (
        contentTypeHeader == "image/vnd.radiance" ||
        contentTypeHeader == "image/x-hdr") {
      info.format = engine::ImageFormat::HDR;
    } else if (
        contentTypeHeader == "image/exr" ||
        contentTypeHeader == "image/x-exr" ||
        contentTypeHeader == "application/x-exr") {
      info.format = engine::ImageFormat::EXR;
    }
  }

  return info;
}

ImageInfo imageInfoFromFile(const std::string& fileName) {
  NSString* filePath = diamond::toNSString(fileName);
  if (filePath == nil) {
    return {};
  }

  CFStringRef keys[1];
  CFBooleanRef values[1];
  keys[0] = kCGImageSourceShouldCache;
  values[0] = kCFBooleanFalse;

  CFDictionaryRef dict = CFDictionaryCreate(
      NULL,
      (const void**)keys,
      (const void**)values,
      1,
      &kCFCopyStringDictionaryKeyCallBacks,
      &kCFTypeDictionaryValueCallBacks);

  NSURL* url = [NSURL fileURLWithPath:filePath];
  CGImageSourceRef source =
      CGImageSourceCreateWithURL((__bridge CFURLRef)url, dict);
  CFRelease(dict);
  if (!source) {
    return {};
  }

  ImageInfo info = ImageInfoFromImageSource(source);
  CFRelease(source);

  // If the metadata from CGImage doesn't contain the info, then we fall back
  // to use the file extension
  if (info.format == engine::ImageFormat::INVALID) {
    info.format = engine::imageFormatForExtension(
        diamond::fromNSString(filePath.pathExtension));
  }

  return info;
}

static CGImageRef
imageToRGBAImage(CGImageRef image, size_t width, size_t height) {
  if (width == 0 || height == 0 || image == nil) {
    return nil;
  }

  CGColorSpaceRef colorSpace = CGColorSpaceCreateWithName(kCGColorSpaceSRGB);
  CGContextRef ctx = CGBitmapContextCreate(
      nil,
      width,
      height,
      8, // bit per component
      static_cast<size_t>(width * 4), // each pixel is 4 bytes (r, g, b, a)
      colorSpace,
      kCGImageAlphaPremultipliedLast);
  CGColorSpaceRelease(colorSpace);

  if (ctx == nil) {
    return nil;
  }

  CGContextSetInterpolationQuality(ctx, kCGInterpolationHigh);
  CGContextDrawImage(ctx, CGRectMake(0.0, 0.0, width, height), image);

  CGImageRef newImage = CGBitmapContextCreateImage(ctx);

  CGContextRelease(ctx);
  return newImage;
}

static PixelData pixelDataFromProvider(
    const CGDataProviderRef dataProvider,
    const ImageInfo& info) {
  PixelData pxData;
  pxData.width = std::trunc(info.width);
  pxData.height = std::trunc(info.height);
  pxData.format = info.format;
  pxData.channels = 4;

  if (pxData.width == 0 || pxData.height == 0) {
    return {};
  }

  CGImageRef imageRef = NULL;
  if (info.format == engine::ImageFormat::JPEG) {
    imageRef = CGImageCreateWithJPEGDataProvider(
        dataProvider, NULL, true, kCGRenderingIntentDefault);
  } else if (info.format == engine::ImageFormat::PNG) {
    imageRef = CGImageCreateWithPNGDataProvider(
        dataProvider, NULL, true, kCGRenderingIntentDefault);
  } else if (info.format == engine::ImageFormat::WEBP) {
    CFDataRef imageData = CGDataProviderCopyData(dataProvider);
    imageRef = diamond::webpCreateImage(
        CFDataGetBytePtr(imageData), CFDataGetLength(imageData));
    CFRelease(imageData);
  } else if (
      info.format == engine::ImageFormat::HDR ||
      info.format == engine::ImageFormat::EXR) {
    CGImageSourceRef source =
        CGImageSourceCreateWithDataProvider(dataProvider, NULL);
    if (source != NULL) {
      imageRef = CGImageSourceCreateImageAtIndex(source, 0, NULL);
      CFRelease(source);
    }
  } else {
    // If we couldn't find a format, lets try decoding the image anyway and see
    // if we succeed.
    imageRef = CGImageCreateWithJPEGDataProvider(
        dataProvider, NULL, true, kCGRenderingIntentDefault);
    if (imageRef == NULL) {
      imageRef = CGImageCreateWithPNGDataProvider(
          dataProvider, NULL, true, kCGRenderingIntentDefault);
    }
    if (imageRef == NULL) {
      CFDataRef imageData = CGDataProviderCopyData(dataProvider);
      imageRef = diamond::webpCreateImage(
          CFDataGetBytePtr(imageData), CFDataGetLength(imageData));
      CFRelease(imageData);
    }
  }

  if (imageRef == NULL) {
    return {};
  }

  // Now that we have the image we could read directly the data, but we don't
  // know the pixel format, color, etc But more importantly, we want to
  // standardize the pixel data to be always RGBA no matter what the image had.
  // so the callers can confidently expect the 'right' format.

  const CGImageRef newImage = imageToRGBAImage(
      imageRef,
      static_cast<size_t>(pxData.width),
      static_cast<size_t>(pxData.height));

  CGImageRelease(imageRef);

  if (newImage == nil) {
    return {};
  }

  const CFDataRef data =
      CGDataProviderCopyData(CGImageGetDataProvider(newImage));
  const UInt8* pixelPtr = CFDataGetBytePtr(data);
  const CFIndex dataSize = CFDataGetLength(data);

  pxData.data = std::vector<uint8_t>(pixelPtr, pixelPtr + dataSize);
  CFRelease(data);
  CGImageRelease(newImage);

  return pxData;
}

PixelData pixelDataFromData(const std::vector<uint8_t>& imageData) {
  const CGDataProviderRef dataProvider = CGDataProviderCreateWithData(
      nil, &imageData.front(), imageData.size(), nil);
  auto info = imageInfoFromData(imageData.data(), imageData.size());

  auto pxData = pixelDataFromProvider(dataProvider, info);
  CGDataProviderRelease(dataProvider);

  return pxData;
}

PixelData pixelDataFromFile(const std::string& filePath) {
  const CGDataProviderRef dataProvider =
      CGDataProviderCreateWithFilename(filePath.c_str());
  auto info = imageInfoFromFile(filePath);

  auto pxData = pixelDataFromProvider(dataProvider, info);
  CGDataProviderRelease(dataProvider);

  return pxData;
}

static CGImageRef createImageFromPixelData(const PixelData& pixelData) {
  if (!isPixelDataValid(pixelData)) {
    return nil;
  }

  CGColorSpaceRef colorSpace = CGColorSpaceCreateWithName(kCGColorSpaceSRGB);
  CGContextRef ctx = CGBitmapContextCreateWithData(
      (void*)pixelData.data.data(),
      pixelData.width,
      pixelData.height,
      8,
      pixelData.width * 4,
      colorSpace,
      kCGImageAlphaPremultipliedLast,
      NULL,
      NULL);
  CGColorSpaceRelease(colorSpace);

  if (ctx == nil) {
    return nil;
  }

  const CGImageRef image = CGBitmapContextCreateImage(ctx);
  CGContextRelease(ctx);
  return image;
}

PixelData resizeImagePixelData(
    const PixelData& pixelData,
    const engine::FloatVec2 size) {
  CGImageRef image = createImageFromPixelData(pixelData);
  if (image == nil) {
    return {};
  }

  const CGImageRef scaledImage = imageToRGBAImage(
      image,
      static_cast<size_t>(std::trunc(size.x)),
      static_cast<size_t>(std::trunc(size.y)));

  CGImageRelease(image);
  if (scaledImage == nil) {
    return {};
  }

  const CFDataRef data =
      CGDataProviderCopyData(CGImageGetDataProvider(scaledImage));
  const UInt8* pixelPtr = CFDataGetBytePtr(data);
  const CFIndex dataSize = CFDataGetLength(data);

  PixelData pxData;
  pxData.width = std::trunc(size.x);
  pxData.height = std::trunc(size.y);
  pxData.format = pixelData.format;
  pxData.channels = 4;

  pxData.data = std::vector<uint8_t>(pixelPtr, pixelPtr + dataSize);
  CFRelease(data);
  CGImageRelease(scaledImage);

  return pxData;
}

static const CFStringRef coreTypeFromFormat(const engine::ImageFormat format) {
  switch (format) {
    case engine::ImageFormat::JPEG:
      return (__bridge CFStringRef)UTTypeJPEG.identifier;
    case engine::ImageFormat::GIF:
      return (__bridge CFStringRef)UTTypeGIF.identifier;
    case engine::ImageFormat::WEBP:
      return (__bridge CFStringRef)UTTypeWebP.identifier;
    case engine::ImageFormat::HDR:
      return kRadianceHDRTypeIdentifier;
    case engine::ImageFormat::EXR:
      return kOpenEXRTypeIdentifier;
    case engine::ImageFormat::RAW:
      return (__bridge CFStringRef)UTTypeRAWImage.identifier;
    case engine::ImageFormat::PNG:
    case engine::ImageFormat::INVALID:
      return (__bridge CFStringRef)UTTypePNG.identifier;
  }
}

static bool writePixelDataToDestination(
    CGImageDestinationRef destination,
    const PixelData& pixelData,
    const engine::ImageFormat format,
    const engine::Float quality) {
  CGImageRef image = createImageFromPixelData(pixelData);
  if (image == nil) {
    return false;
  }

  // On JPEG format we can use the quality parameter.
  if (format == engine::ImageFormat::JPEG) {
    CGImageDestinationSetProperties(
        destination, (__bridge CFDictionaryRef) @{
          (__bridge NSString*)kCGImageDestinationLossyCompressionQuality :
              @(std::clamp(quality, 0., 1.))
        });
  }

  CGImageDestinationAddImage(destination, image, nil);
  CGImageRelease(image);

  return CGImageDestinationFinalize(destination);
}

bool writePixelDataToDisk(
    const PixelData& pixelData,
    const std::string& fileName,
    const engine::ImageFormat format,
    const engine::Float quality) {
  if (format == engine::ImageFormat::INVALID) {
    return false;
  }

  NSString* filePath = diamond::toNSString(fileName);
  if (filePath == nil) {
    return false;
  }
  NSURL* fileURL = [NSURL fileURLWithPath:filePath];
  CFURLRef url = (__bridge CFURLRef)fileURL;
  CGImageDestinationRef destination =
      CGImageDestinationCreateWithURL(url, coreTypeFromFormat(format), 1, NULL);
  if (!destination) {
    return false;
  }

  auto result =
      writePixelDataToDestination(destination, pixelData, format, quality);
  CFRelease(destination);
  return result;
}

std::vector<uint8_t> compressedPixelData(
    const PixelData& pixelData,
    const engine::ImageFormat format,
    const engine::Float quality) {
  if (format == engine::ImageFormat::INVALID) {
    return {};
  }
  NSMutableData* mutableData = [NSMutableData data];

  CGImageDestinationRef destination = CGImageDestinationCreateWithData(
      (__bridge CFMutableDataRef)mutableData,
      coreTypeFromFormat(format),
      1,
      NULL);

  if (!destination) {
    return {};
  }

  auto result =
      writePixelDataToDestination(destination, pixelData, format, quality);
  CFRelease(destination);
  if (!result) {
    return {};
  }
  const unsigned char* dataPtr = (const unsigned char*)mutableData.bytes;
  auto dataSize = mutableData.length;
  std::vector<uint8_t> bytes(dataPtr, dataPtr + dataSize);
  return bytes;
}
} // end namespace diamond::image

#endif
