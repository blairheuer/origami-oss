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

#import "DEResourceInfo+AssetManager.h"

#import <AVFoundation/AVFoundation.h>

#import <EditorUtils/CMVideoCodecTypeHelper.h>
#import <Model/DEResourceInfo.h>
#import <Model/DEResourceInfo+Utils.h>

#import "DEAssetManagerConstants.h"

static NSString *const kDEAssetManagerUnknownMsg = @"unknown";

@implementation DEResourceInfo (AssetManager)

- (NSString *)codec
{
  // Don't try to get the codec of something that is not a video
  if (self.type != DEResourceTypeVideo) {
    return kDEAssetManagerUnknownMsg;
  }

  NSURL *url = [self URLForType:DEResourceInfoURLTypeFile];
  if (!url) {
    return kDEAssetManagerUnknownMsg;
  }

  NSString *codec = codecFromVideoURL(url);
  return codec ?: kDEAssetManagerUnknownMsg;
}

static NSString *codecFromVideoURL(NSURL *videoFileURL)
{
  CMFormatDescriptionRef desc = formatDescriptionFromVideoURL(videoFileURL);
  CMVideoCodecType formatCodec = CMFormatDescriptionGetMediaSubType(desc);
  return [CMVideoCodecTypeHelper stringFromCodec:formatCodec];
}

- (NSString *)colorProfile
{
  // Don't try to get the colorProfile of something that is not a photo
  if (self.type != DEResourceTypeImage) {
    return kDEAssetManagerUnknownMsg;
  }

  NSURL *imageFileURL = [self URLForType:DEResourceInfoURLTypeFile];
  if (!imageFileURL) {
    return nil;
  }
  NSImage *image = [[NSImage alloc] initWithContentsOfURL:imageFileURL];
  CGImageRef CGImage = [image CGImageForProposedRect:nil context:nil hints:nil];
  NSBitmapImageRep *rep = [[NSBitmapImageRep alloc] initWithCGImage:CGImage];
  NSColorSpace *colorSpace = rep.colorSpace;
  NSString *colorSpaceString = colorSpace.localizedName;
  return colorSpaceString;
}

- (NSString *)videoProfile
{
  // Don't try to get the video profile of something that is not a video
  if (self.type != DEResourceTypeVideo) {
    return kDEAssetManagerUnknownMsg;
  }

  NSURL *url = [self URLForType:DEResourceInfoURLTypeFile];
  if (!url) {
    return kDEAssetManagerUnknownMsg;
  }

  NSString *profile = videoProfileFromVideoURL(url);
  return profile ?: kDEAssetManagerUnknownMsg;
}

static NSString *videoProfileFromVideoURL(NSURL *videoFileURL)
{
  CMFormatDescriptionRef desc = formatDescriptionFromVideoURL(videoFileURL);
  if (!desc) {
    return kDEAssetManagerUnknownMsg;
  }
  CFPropertyListRef colorProfile = CMFormatDescriptionGetExtension(desc, kCMFormatDescriptionExtension_ColorPrimaries);
  NSString *profile;
  // From AVFoundation documentation: ColorSync uses these video parameters to generate one of the following video color spaces:
  // SD (SMPTE-C)
  // HD (Rec. 709)
  // P3 (D65)
  // UHD (Rec. 2020)
  if (colorProfile == kCMFormatDescriptionColorPrimaries_ITU_R_709_2) {
    profile = @"High Definition (HD)";
  } else if (colorProfile == kCMFormatDescriptionColorPrimaries_SMPTE_C) {
    profile = @"Standard Definition (SD)";
  } else if (colorProfile == kCMFormatDescriptionColorPrimaries_P3_D65) {
    profile = @"P3";
  } else if (colorProfile == kCMFormatDescriptionColorPrimaries_ITU_R_2020) {
    profile = @"Ultra High Definition (UHD)";
  }

  return profile;
}

static CMFormatDescriptionRef formatDescriptionFromVideoURL(NSURL *videoFileURL)
{
  AVURLAsset *videoAsset = [AVURLAsset URLAssetWithURL:videoFileURL options:nil];
  NSArray *tracks = [videoAsset tracksWithMediaType:AVMediaTypeVideo];
  AVAssetTrack *videoTrack = tracks.firstObject;
  if (!videoTrack) {
    return nil;
  }
  CMFormatDescriptionRef desc = (__bridge CMFormatDescriptionRef)[videoTrack.formatDescriptions firstObject];
  if (!desc) {
    return nil;
  }
  return desc;
}

- (NSString *)resolution
{
  // Don't try to get the resolution of something that is not a photo
  if (self.type != DEResourceTypeImage) {
    return kDEAssetManagerUnknownMsg;
  }

  NSURL *imageFileURL = [self URLForType:DEResourceInfoURLTypeFile];
  NSImage *image = [[NSImage alloc] initWithContentsOfURL:imageFileURL];
  if (!image) {
    return nil;
  }
  CGImageRef CGImage = [image CGImageForProposedRect:nil context:nil hints:nil];
  NSBitmapImageRep *rep = [[NSBitmapImageRep alloc] initWithCGImage:CGImage];

  NSSize pointsSize = image.size;
  NSSize pixelSize = NSMakeSize(rep.pixelsWide, rep.pixelsHigh);
  NSNumber *currentDPI;
  if (pointsSize.width != 0) {
    currentDPI = [NSNumber numberWithFloat:ceilf((72.0f * pixelSize.width) / pointsSize.width)];
  }
  return currentDPI != nil ? [NSString stringWithFormat:@"%@ pixels/inch", currentDPI] : kDEAssetManagerUnknownMsg;
}

- (NSString *)formattedDuration
{
  int seconds = (static_cast<int>([self duration]) % 60);
  int minutes = (static_cast<int>([self duration]) / 60);

  return [NSString stringWithFormat:@"%02d:%02d", minutes, seconds];
}

@end
