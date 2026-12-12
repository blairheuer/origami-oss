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

#import "DRImage.h"

#import <algorithm>
#import <vector>

#import <ImageIO/ImageIO.h>
#import <QuartzCore/QuartzCore.h>
#import <UniformTypeIdentifiers/UniformTypeIdentifiers.h>

#if TARGET_OS_OSX
#import <AppKit/AppKit.h>
#endif

#import <DEReportObjC/DEReportObjC.h>
#import <Utils/DESafeAccess.h>

NS_ASSUME_NONNULL_BEGIN

static NSString *const DRImageErrorDomain = @"com.fb.origami.drimage";

/// Used when a GIF frame carries no delay.
static const NSTimeInterval kDRImageDefaultGIFFrameDelay = 0.1;
/// Shorter GIF frame delays are raised to this value.
static const NSTimeInterval kDRImageMinimumGIFFrameDelay = 0.016;

static NSTimeInterval DRImageGIFFrameDelay(CGImageSourceRef imageSource, size_t index)
{
  NSDictionary *const properties = CFBridgingRelease(CGImageSourceCopyPropertiesAtIndex(imageSource, index, NULL));
  NSDictionary *const gifProperties = DESafeDictionary(properties[(__bridge NSString *)kCGImagePropertyGIFDictionary]);
  NSNumber *const delay = DESafeNumber(gifProperties[(__bridge NSString *)kCGImagePropertyGIFUnclampedDelayTime])
    ?: DESafeNumber(gifProperties[(__bridge NSString *)kCGImagePropertyGIFDelayTime]);
  return std::max(delay ? delay.doubleValue : kDRImageDefaultGIFFrameDelay, kDRImageMinimumGIFFrameDelay);
}

@implementation DRImage {
#if !TARGET_OS_IPHONE
  diamond::engine::Float _scale;
  CGImageRef _imageRef;
#endif
}

+ (nullable DRImage *)imageWithCGImage:(CGImageRef)image scale:(diamond::engine::Float)scale
{
#if TARGET_OS_IPHONE
  return [[DRImage alloc] initWithCGImage:image scale:scale orientation:UIImageOrientationUp];
#else
  DRImage *renderImage = [[DRImage alloc] init];
  renderImage->_scale = scale;
  CGImageRetain(image);
  renderImage->_imageRef = image;

  return renderImage;
#endif
}

- (void)unpackAnimatedImagesIfNeeded:(nullable NSData *)animatedImageData
{
  if (!animatedImageData || _animatedImageAnimation) {
    return;
  }

  id const source = CFBridgingRelease(CGImageSourceCreateWithData((__bridge CFDataRef)animatedImageData, NULL));
  if (!source) {
    return;
  }
  CGImageSourceRef const imageSource = (__bridge CGImageSourceRef)source;

  const size_t imageCount = CGImageSourceGetCount(imageSource);
  NSMutableArray *const frames = [NSMutableArray arrayWithCapacity:imageCount];
  std::vector<NSTimeInterval> frameEndTimes;
  frameEndTimes.reserve(imageCount);
  NSTimeInterval totalDuration = 0;
  for (size_t index = 0; index < imageCount; index++) {
    id const frame = CFBridgingRelease(CGImageSourceCreateImageAtIndex(imageSource, index, NULL));
    if (!frame) {
      continue;
    }
    [frames addObject:frame];
    totalDuration += DRImageGIFFrameDelay(imageSource, index);
    frameEndTimes.push_back(totalDuration);
  }
  if (frames.count == 0) {
    return;
  }

  NSMutableArray<NSNumber *> *const keyTimes = [NSMutableArray arrayWithCapacity:frameEndTimes.size()];
  for (const NSTimeInterval endTime : frameEndTimes) {
    [keyTimes addObject:@(endTime / totalDuration)];
  }

  CAKeyframeAnimation *const animation = [CAKeyframeAnimation animationWithKeyPath:@"contents"];
  animation.values = frames;
  animation.keyTimes = keyTimes;
  animation.duration = totalDuration;
  animation.calculationMode = kCAAnimationDiscrete;
  animation.timingFunction = [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionLinear];
  animation.repeatCount = HUGE_VALF;
  animation.fillMode = kCAFillModeForwards;
  animation.removedOnCompletion = NO;
  _animatedImageAnimation = animation;
}

#if !TARGET_OS_IPHONE
- (void)dealloc
{
  CGImageRelease(_imageRef);
}

- (nullable CGImageRef)CGImage
{
  return _imageRef;
}

- (diamond::engine::Float)scale
{
  return _scale;
}

#endif

- (BOOL)saveToURL:(NSURL *)fileURL error:(NSError **)error
{
#if TARGET_OS_IPHONE
  NSData *imageData = UIImagePNGRepresentation(self);
  return [imageData writeToURL:fileURL options:NSDataWritingAtomic error:error];
#else
  CFURLRef url = (__bridge CFURLRef)fileURL;
  CGImageDestinationRef destination =
    CGImageDestinationCreateWithURL(url, (__bridge CFStringRef)UTTypePNG.identifier, 1, NULL);
  if (!destination) {
    if (error) {
      NSString *errStr = [NSString
        stringWithFormat:NSLocalizedString(@"Failed to create Image Destination for %@", @"Image export error"),
                         fileURL.path];
      *error = [NSError errorWithDomain:DRImageErrorDomain
                                   code:DRImagePathFailedExportError
                               userInfo:@{NSLocalizedFailureReasonErrorKey : errStr}];
      DECReportMustFix(@"Image destination creation error: %@", (*error));
    }

    return NO;
  }

  CGImageDestinationAddImage(destination, self.CGImage, nil);

  if (!CGImageDestinationFinalize(destination)) {
    if (error) {
      NSString *errStr = [NSString
        stringWithFormat:NSLocalizedString(@"Failed to write Image to %@", @"Image export error"), fileURL.path];
      *error = [NSError errorWithDomain:DRImageErrorDomain
                                   code:DRImageFailedToWriteExportError
                               userInfo:@{NSLocalizedFailureReasonErrorKey : errStr}];
      DECReportMustFix(@"Finalize image destination error:%@ ", (*error));
    }

    CFRelease(destination);
    return NO;
  }

  CFRelease(destination);
  return YES;
#endif
}

#if !TARGET_OS_IPHONE
- (CGSize)size
{
  size_t w = CGImageGetWidth(self.CGImage);
  size_t h = CGImageGetHeight(self.CGImage);
  return CGSizeMake(static_cast<CGFloat>(w), static_cast<CGFloat>(h));
}

#endif

- (nullable NSData *)dataRepresentation
{
#if TARGET_OS_IPHONE
  return UIImagePNGRepresentation(self);
#else
  NSBitmapImageRep *imgRep = [[NSBitmapImageRep alloc] initWithCGImage:self.CGImage];
  return [imgRep representationUsingType:NSBitmapImageFileTypePNG properties:@{}];
#endif
}

@end

NS_ASSUME_NONNULL_END
