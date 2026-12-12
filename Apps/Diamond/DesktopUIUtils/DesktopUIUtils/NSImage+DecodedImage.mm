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

#import "NSImage+DecodedImage.h"

#import <CoreGraphics/CoreGraphics.h>
#import <ImageIO/ImageIO.h>
#import <UniformTypeIdentifiers/UniformTypeIdentifiers.h>

#import <ImageUtils/DImageUtilWebP.h>
#import <Utils/CGImageHelpers.h>

NS_ASSUME_NONNULL_BEGIN

@implementation NSImage (DecodedImage)

+ (nullable NSImage *)de_imageWithData:(NSData *)data type:(nullable NSString *)type
{
  if ([type isEqualToString:UTTypePDF.identifier]) {
    return [self _decodePDFWithData:data];
  } else if ([type isEqualToString:UTTypeGIF.identifier]) {
    return [[NSImage alloc] initWithData:data];
  } else if ([type isEqualToString:UTTypeWebP.identifier]) {
    auto *const bytes = data.bytes;
    CGImageRef image = diamond::webpCreateImage(static_cast<const uint8_t *>(bytes), static_cast<size_t>(data.length));
    const CGSize size = CGSizeMake(CGImageGetWidth(image), CGImageGetHeight(image));
    auto *const result = [[NSImage alloc] initWithCGImage:image size:size];
    CGImageRelease(image);
    return result;
  } else if ([type isEqualToString:@"public.radiance"] || [type isEqualToString:@"com.ilm.openexr-image"]) {
    CGImageSourceRef source = CGImageSourceCreateWithData((__bridge CFDataRef)data, NULL);
    if (!source) {
      return nil;
    }

    CGImageRef image = CGImageSourceCreateImageAtIndex(source, 0, NULL);
    CFRelease(source);
    if (!image) {
      return nil;
    }

    const CGSize size = CGSizeMake(CGImageGetWidth(image), CGImageGetHeight(image));
    auto *const result = [[NSImage alloc] initWithCGImage:image size:size];
    CGImageRelease(image);
    return result;
  } else {
    NSImage *image = nil;

    CGSize size;
    CGImageRef gImage = diamond::cgImage::createWithDataOutputSize(data, type, &size);
    if (gImage) {
      image = [[NSImage alloc] initWithCGImage:gImage size:size];
      CGImageRelease(gImage);
    }

    return image;
  }
}

+ (NSImage *)_decodePDFWithData:(NSData *)data
{
  NSImage *pdfImage = [[NSImage alloc] initWithData:data];

  CGImageRef gImage = [pdfImage CGImageForProposedRect:NULL context:nil hints:nil];

  NSImage *image = [[NSImage alloc] initWithCGImage:gImage size:pdfImage.size];

  return image;
}

+ (nullable NSImage *)de_placeholderImageWithSize:(CGSize)size scale:(CGFloat)scale
{
  NSImage *image = nil;
  CGImageRef gImage = diamond::cgImage::createPlaceholderForBrokenImage(size, scale);
  if (gImage) {
    image = [[NSImage alloc] initWithCGImage:gImage size:size];
    CGImageRelease(gImage);
  }

  return image;
}

@end

NS_ASSUME_NONNULL_END
