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

#import <XCTest/XCTest.h>

#import <Utils/CGImageHelpers.h>

@interface CGImageHelpersTests : XCTestCase

@end

@implementation CGImageHelpersTests

- (void)testDecodeWithOrientationPreserves16BitIntegerComponents
{
  uint16_t pixels[] = {
    0x1111,
    0x2222,
    0x3333,
    0xFFFF,
    0x4444,
    0x5555,
    0x6666,
    0xFFFF,
  };

  CGColorSpaceRef colorSpace = CGColorSpaceCreateWithName(kCGColorSpaceSRGB);
  CGDataProviderRef provider = CGDataProviderCreateWithData(NULL, pixels, sizeof(pixels), NULL);
  CGImageRef sourceImage = CGImageCreate(2,
                                         1,
                                         16,
                                         64,
                                         sizeof(uint16_t) * 4 * 2,
                                         colorSpace,
                                         kCGBitmapByteOrder16Host | kCGImageAlphaPremultipliedLast,
                                         provider,
                                         NULL,
                                         false,
                                         kCGRenderingIntentDefault);
  if (sourceImage == NULL) {
    XCTFail(@"Expected to create a 16-bit source image");
    CGDataProviderRelease(provider);
    CGColorSpaceRelease(colorSpace);
    return;
  }

  CGImageRef decodedImage = diamond::cgImage::decodeWithOrientation(sourceImage, kCGImagePropertyOrientationUp);
  if (decodedImage == NULL) {
    XCTFail(@"Expected to decode a 16-bit source image");
    CGImageRelease(sourceImage);
    CGDataProviderRelease(provider);
    CGColorSpaceRelease(colorSpace);
    return;
  }

  XCTAssertEqual(CGImageGetBitsPerComponent(decodedImage), 16);
  XCTAssertEqual(CGImageGetBitsPerPixel(decodedImage), 64);

  CGImageRelease(decodedImage);
  CGImageRelease(sourceImage);
  CGDataProviderRelease(provider);
  CGColorSpaceRelease(colorSpace);
}

@end
