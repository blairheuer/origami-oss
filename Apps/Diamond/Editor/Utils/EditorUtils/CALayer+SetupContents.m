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

#import "CALayer+SetupContents.h"

#import <Foundation/Foundation.h>
#import <QuartzCore/QuartzCore.h>

#import <AppKit/NSImage.h>

@implementation CALayer (SetupContents)


- (void)setupContentsWithImage:(NSImage *)image edgeInsets:(NSEdgeInsets)insets
{
  // FIXME: This method does not currently handle UIImageResizingModeTile, which is the default on iOS 6.
  // I'm not sure of a way to use CALayer directly to perform such tiling on the GPU, though the stretch is handled by the GPU,
  // and CALayer.h documents the fact that contentsCenter is used to stretch the pixels.

  if (image) {
    CGFloat scale = [image recommendedLayerContentsScale:2.0];
    CGImageRef imgr = [image CGImageForProposedRect:NULL context:NULL hints:nil];
    [self setupContentsWithCGImage:imgr scale:scale edgeInsets:insets];
  }
}


- (void)setupContentsWithCGImage:(CGImageRef)image scale:(CGFloat)scale edgeInsets:(NSEdgeInsets)insets
{
  // FIXME: This method does not currently handle UIImageResizingModeTile, which is the default on iOS 6.
  // I'm not sure of a way to use CALayer directly to perform such tiling on the GPU, though the stretch is handled by the GPU,
  // and CALayer.h documents the fact that contentsCenter is used to stretch the pixels.

  if (image) {
    self.contents = (__bridge id)image;
    self.contentsScale = scale;

    CGSize imageSize = {CGImageGetWidth(image) / scale, CGImageGetHeight(image) / scale};

    // These are lifted from what UIImageView does by experimentation. Without these exact values, the stretching is slightly off.
    const float halfPixelFudge = 0.49f;
    const float otherPixelFudge = 0.02f;
    // Convert to unit coordinates for the contentsCenter property.
    CGRect contentsCenter = CGRectMake(0.0f, 0.0f, 1.0f, 1.0f);
    if (insets.left > 0 || insets.right > 0) {
      contentsCenter.origin.x = ((insets.left + halfPixelFudge) / imageSize.width);
      contentsCenter.size.width =
        (imageSize.width - (insets.left + insets.right + 1.f) + otherPixelFudge) / imageSize.width;
    }
    if (insets.top > 0 || insets.bottom > 0) {
      contentsCenter.origin.y = ((insets.top + halfPixelFudge) / imageSize.height);
      contentsCenter.size.height =
        (imageSize.height - (insets.top + insets.bottom + 1.f) + otherPixelFudge) / imageSize.height;
    }
    self.contentsGravity = kCAGravityResize;
    self.contentsCenter = contentsCenter;
  } else {
    self.contents = nil;
  }
}

@end
