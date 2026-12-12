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

#import "NSData+DEAdditions.h"

#if TARGET_OS_OSX
#import <AppKit/AppKit.h>
#endif
#import <CommonCrypto/CommonDigest.h>
#import <DEReportObjC/DEReportObjC.h>
#import <diamond/utils/math.h>

#import "NSImage+DEAdditions.h"

@implementation NSData (DEHash)

- (nonnull NSData *)hashData
{
  unsigned char digest[CC_SHA256_DIGEST_LENGTH];
  CC_SHA256(self.bytes, (CC_LONG)self.length, digest);
  return [NSData dataWithBytes:digest length:CC_SHA256_DIGEST_LENGTH];
}

+ (nullable NSData *)generateImageDataFromURL:(nonnull NSURL *)imageURL withScale:(float)scale
{
  // Early return, we can't even create an image from this.
  if (imageURL.absoluteString.length == 0 || ![imageURL checkResourceIsReachableAndReturnError:nil]) {
    return nil;
  }

#if TARGET_OS_OSX
  // If the scale is 1, we don't need to rescale it.
  if (diamond::math::FloatsEqual(scale, 1.f)) {
    NSError *dataConversionError = nil;
    NSData *const imageData = [NSData dataWithContentsOfURL:imageURL options:0 error:&dataConversionError];
    if (dataConversionError || !imageData) {
      DEReportMustFix(@"Error converting file at URL: %@ to NSData. Error: %@", imageURL, dataConversionError);
      return nil;
    }

    return imageData;
  }

  // Otherwise, reconstruct the image from the URL so that we can rescale it.
  NSImage *imageFromURL = [[NSImage alloc] initWithContentsOfURL:imageURL];
  if (!imageFromURL) {
    return nil;
  }

  imageFromURL = [imageFromURL imageScaled:scale];
  NSData *scaledImageData = [imageFromURL TIFFRepresentation];
  NSBitmapImageRep *scaledImageRep = [NSBitmapImageRep imageRepWithData:scaledImageData];
  scaledImageData = [scaledImageRep representationUsingType:NSBitmapImageFileTypePNG properties:@{}];

  return scaledImageData;
#endif
  return nil;
}

@end
