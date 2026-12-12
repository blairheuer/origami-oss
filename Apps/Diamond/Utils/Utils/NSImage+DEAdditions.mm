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

#import "NSImage+DEAdditions.h"

#if TARGET_OS_OSX

@implementation NSImage (DEAdditions)

- (NSImage *)imageScaled:(CGFloat)scale
{
  if (NSImageRep *const imageRep = self.representations.firstObject) {
    const CGFloat pixelWidthMultipliedByScale = (CGFloat(imageRep.pixelsWide) * scale);
    const CGFloat pixelHeightMultipliedByScale = (CGFloat(imageRep.pixelsHigh) * scale);
    return [self withSize:CGSizeMake(pixelWidthMultipliedByScale, pixelHeightMultipliedByScale)];
  } else {
    const CGFloat widthMultipliedByScale = (self.size.width * scale);
    const CGFloat heightMultipliedByScale = (self.size.height * scale);
    return [self withSize:CGSizeMake(widthMultipliedByScale, heightMultipliedByScale)];
  }
}

- (NSImage *)withSize:(CGSize)size
{
  if (!self.isValid) {
    return self;
  }

  // Create a new NSImage with the desired size
  NSImage *resizedImage = [[NSImage alloc] initWithSize:size];
  [resizedImage lockFocus];

  // Get the Core Graphics context
  CGContextRef context = [[NSGraphicsContext currentContext] CGContext];

  // Set high-quality rendering parameters
  CGContextSetInterpolationQuality(context, kCGInterpolationHigh);
  CGContextSetShouldAntialias(context, YES);
  CGContextSetAllowsAntialiasing(context, YES);

  // Draw the original image in the context, scaling it to the new size
  [self drawInRect:NSMakeRect(0, 0, size.width, size.height)
          fromRect:NSZeroRect
         operation:NSCompositingOperationCopy
          fraction:1.0];

  [resizedImage unlockFocus];
  return resizedImage;
}

- (NSImage *)withTemplate:(BOOL)isTemplate
{
  [self setTemplate:isTemplate];
  return self;
}

@end

#endif
