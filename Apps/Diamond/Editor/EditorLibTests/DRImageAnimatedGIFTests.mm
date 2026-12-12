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

#import <ImageIO/ImageIO.h>
#import <QuartzCore/QuartzCore.h>
#import <UniformTypeIdentifiers/UniformTypeIdentifiers.h>
#import <XCTest/XCTest.h>

#import <RendererBase/DRImage.h>

NS_ASSUME_NONNULL_BEGIN

@interface DRImageAnimatedGIFTests : XCTestCase
@end

@implementation DRImageAnimatedGIFTests

/// A 2x2 GIF with one solid frame per delay, each frame a different gray.
static NSData *_gifWithFrameDelays(NSArray<NSNumber *> *delays)
{
  NSMutableData *const data = [NSMutableData data];
  CGImageDestinationRef const destination = CGImageDestinationCreateWithData(
    (__bridge CFMutableDataRef)data, (__bridge CFStringRef)UTTypeGIF.identifier, delays.count, NULL);
  CGColorSpaceRef const colorSpace = CGColorSpaceCreateWithName(kCGColorSpaceSRGB);
  CGContextRef const context = CGBitmapContextCreate(NULL, 2, 2, 8, 0, colorSpace, kCGImageAlphaPremultipliedLast);
  CGColorSpaceRelease(colorSpace);
  [delays enumerateObjectsUsingBlock:^(NSNumber *delay, NSUInteger index, BOOL *stop) {
    const CGFloat gray = static_cast<CGFloat>(index + 1) / static_cast<CGFloat>(delays.count);
    CGContextSetRGBFillColor(context, gray, gray, gray, 1);
    CGContextFillRect(context, CGRectMake(0, 0, 2, 2));
    CGImageRef const frame = CGBitmapContextCreateImage(context);
    NSDictionary *const gifProperties = @ {(__bridge NSString *)kCGImagePropertyGIFDelayTime : delay};
    NSDictionary *const properties = @ {(__bridge NSString *)kCGImagePropertyGIFDictionary : gifProperties};
    CGImageDestinationAddImage(destination, frame, (__bridge CFDictionaryRef)properties);
    CGImageRelease(frame);
  }];
  CGContextRelease(context);
  CGImageDestinationFinalize(destination);
  CFRelease(destination);
  return data;
}

static DRImage *_Nullable _placeholderImage()
{
  CGColorSpaceRef const colorSpace = CGColorSpaceCreateWithName(kCGColorSpaceSRGB);
  CGContextRef const context = CGBitmapContextCreate(NULL, 1, 1, 8, 0, colorSpace, kCGImageAlphaPremultipliedLast);
  CGColorSpaceRelease(colorSpace);
  CGImageRef const cgImage = CGBitmapContextCreateImage(context);
  CGContextRelease(context);
  DRImage *const image = [DRImage imageWithCGImage:cgImage scale:1];
  CGImageRelease(cgImage);
  return image;
}

- (void)test_framesKeepTheirDelays_andDelaysBelowTheMinimumAreRaised
{
  DRImage *_Nullable const image = _placeholderImage();

  [image unpackAnimatedImagesIfNeeded:_gifWithFrameDelays(@[ @0.5, @0.25, @0.01 ])];

  CAKeyframeAnimation *const animation = image.animatedImageAnimation;
  XCTAssertNotNil(animation);
  XCTAssertEqualObjects(animation.keyPath, @"contents");
  XCTAssertEqual(animation.values.count, 3u);
  XCTAssertEqualWithAccuracy(animation.duration, 0.766, 1e-6);
  XCTAssertEqual(animation.keyTimes.count, 3u);
  XCTAssertEqualWithAccuracy(animation.keyTimes[0].doubleValue, 0.5 / 0.766, 1e-6);
  XCTAssertEqualWithAccuracy(animation.keyTimes[1].doubleValue, 0.75 / 0.766, 1e-6);
  XCTAssertEqualWithAccuracy(animation.keyTimes[2].doubleValue, 1.0, 1e-6);
  XCTAssertEqualObjects(animation.calculationMode, kCAAnimationDiscrete);
  XCTAssertEqual(animation.repeatCount, HUGE_VALF);
  XCTAssertFalse(animation.removedOnCompletion);
}

- (void)test_dataThatIsNotAnImage_makesNoAnimation
{
  DRImage *_Nullable const image = _placeholderImage();

  [image unpackAnimatedImagesIfNeeded:[@"not an image" dataUsingEncoding:NSUTF8StringEncoding]];

  XCTAssertNil(image.animatedImageAnimation);
}

@end

NS_ASSUME_NONNULL_END
