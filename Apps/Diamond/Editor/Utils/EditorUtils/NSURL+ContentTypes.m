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

#import "NSURL+ContentTypes.h"

#import <AVFoundation/AVMediaFormat.h>
#import <Foundation/Foundation.h>
#import <UniformTypeIdentifiers/UniformTypeIdentifiers.h>

#import <DEReportObjC/DEReportObjC.h>

#pragma mark - UTTypes for Studio

static NSString *const kDPlatformRadianceUTTypeIdentifier = @"public.radiance";
static NSString *const kDPlatformOpenEXRUTTypeIdentifier = @"com.ilm.openexr-image";

NS_INLINE NSSet *imageUTTypes(void)
{
  static NSSet *types = nil;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    types = [NSSet setWithObjects:UTTypePDF.identifier,
                                  @"com.adobe.photoshop-image",
                                  UTTypePNG.identifier,
                                  UTTypeJPEG.identifier,
                                  UTTypeTIFF.identifier,
                                  UTTypeGIF.identifier,
                                  UTTypeWebP.identifier,
                                  kDPlatformRadianceUTTypeIdentifier,
                                  kDPlatformOpenEXRUTTypeIdentifier,
                                  UTTypeImage.identifier,
                                  nil];
  });
  return types;
}

NS_INLINE NSSet *videoUTTypes(void)
{
  static NSSet *types = nil;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    types = [NSSet setWithObjects:UTTypeMPEG.identifier,
                                  UTTypeMPEG4Movie.identifier,
                                  UTTypeMovie.identifier,
                                  UTTypeAVI.identifier,
                                  UTTypeVideo.identifier,
                                  UTTypeQuickTimeMovie.identifier,
                                  nil];
  });
  return types;
}

NS_INLINE NSSet *soundUTTypes(void)
{
  static NSSet *types = nil;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    types = [NSSet
      setWithObjects:UTTypeMP3.identifier, UTTypeWAV.identifier, UTTypeAudio.identifier, (id)AVFileTypeAppleM4A, nil];
  });
  return types;
}

NS_INLINE NSSet *dataUTTypes(void)
{
  static NSSet *types = nil;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    types = [NSSet
      setWithObjects:UTTypeJSON.identifier, UTTypeCommaSeparatedText.identifier, UTTypePlainText.identifier, nil];
  });
  return types;
}

NS_INLINE NSSet *scriptUTTypes(void)
{
  static NSSet *types = nil;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    types = [NSSet setWithObjects:UTTypeJavaScript.identifier, nil];
  });
  return types;
}

NS_INLINE NSSet<NSString *> *keyframesUTTypes(void)
{
  static NSSet *types = nil;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    types = [NSSet setWithObjects:[UTType typeWithFilenameExtension:@"kf"].identifier, nil];
  });
  return types;
}

NS_INLINE NSSet<NSString *> *lottieUTTypes(void)
{
  static NSSet *types = nil;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    types = [NSSet setWithObjects:[UTType typeWithFilenameExtension:@"lottie"].identifier, nil];
  });
  return types;
}

NS_INLINE NSSet<NSString *> *model3DUTTypes(void)
{
  static NSSet *types = nil;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    // An unrecognised extension yields a nil identifier, which would terminate
    // a `setWithObjects:` argument list early and silently drop every type
    // after it.
    NSMutableSet<NSString *> *mutableTypes = [NSMutableSet set];
    for (NSString *extension in @[ @"dae", @"usdz" ]) {
      NSString *identifier = [UTType typeWithFilenameExtension:extension].identifier;
      if (identifier != nil) {
        [mutableTypes addObject:identifier];
      }
    }
    types = [mutableTypes copy];
  });
  return types;
}

@implementation NSURL (ContentTypes)

- (NSString *)UTTypeIdentifier
{
  NSString *pathExtension = self.pathExtension;
  DEReportMustFixIfNil(pathExtension, @"Expected URL to have a path extension: %@", self);
  return [UTType typeWithFilenameExtension:pathExtension ?: @""].identifier;
}

- (BOOL)canBeInsertedAsResource
{
  NSString *type = [self UTTypeIdentifier];
  if (!type) {
    return NO;
  }

  return [imageUTTypes() containsObject:type] || [videoUTTypes() containsObject:type] ||
    [soundUTTypes() containsObject:type] || [scriptUTTypes() containsObject:type] ||
    [keyframesUTTypes() containsObject:type] || [dataUTTypes() containsObject:type] ||
    [lottieUTTypes() containsObject:type] || [model3DUTTypes() containsObject:type];
}

+ (NSString *)descriptionForUTType:(NSString *)UTTypeIdentifier
{
  static NSDictionary<NSString *, NSString *> *typesMap = nil;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    typesMap = @ {
      UTTypePDF.identifier : NSLocalizedString(@"PDF document", @"UTI Type description for PDF"),
      UTTypePNG.identifier : NSLocalizedString(@"PNG image", @"UTI Type description for PNG"),
      UTTypeJPEG.identifier : NSLocalizedString(@"JPEG image", @"UTI Type description for JPEG"),
      UTTypeTIFF.identifier : NSLocalizedString(@"TIFF image", @"UTI Type description for TIFF"),
      UTTypeGIF.identifier : NSLocalizedString(@"GIF image", @"UTI Type description for GIF"),
      UTTypeWebP.identifier : NSLocalizedString(@"WebP image", @"UTI Type description for WebP"),
      kDPlatformRadianceUTTypeIdentifier :
        NSLocalizedString(@"Radiance HDR image", @"UTI Type description for Radiance HDR"),
      kDPlatformOpenEXRUTTypeIdentifier : NSLocalizedString(@"OpenEXR image", @"UTI Type description for OpenEXR"),
      UTTypeImage.identifier : NSLocalizedString(@"Image", @"UTI Type description for Image"),
      UTTypeMPEG.identifier : NSLocalizedString(@"MPEG movie", @"UTI Type description for MPEG"),
      UTTypeMPEG4Movie.identifier : NSLocalizedString(@"MPEG-4 movie", @"UTI Type description for MPEG-4"),
      UTTypeMovie.identifier : NSLocalizedString(@"Movie", @"UTI Type description for Movie"),
      UTTypeAVI.identifier : NSLocalizedString(@"AVI movie", @"UTI Type description for AVI"),
      UTTypeVideo.identifier : NSLocalizedString(@"Video", @"UTI Type description for "),
      UTTypeQuickTimeMovie.identifier : NSLocalizedString(@"QuickTime movie", @"UTI Type description for QuickTime"),
      UTTypeMP3.identifier : NSLocalizedString(@"MP3 audio", @"UTI Type description for MP3"),
      UTTypeWAV.identifier : NSLocalizedString(@"Waveform audio", @"UTI Type description for WAV"),
      UTTypeAudio.identifier : NSLocalizedString(@"Audio", @"UTI Type description for Audio"),
      UTTypeJSON.identifier : NSLocalizedString(@"JSON", @"UTI Type description for JSON"),
      UTTypeCommaSeparatedText.
      identifier : NSLocalizedString(@"Comma-separated values", @"UTI Type description for CVS"),
      UTTypePlainText.identifier : NSLocalizedString(@"Text", @"UTI Type description for Text"),
      UTTypeJavaScript.identifier : NSLocalizedString(@"JavaScript", @"UTI Type description for JavaScript"),
      AVFileTypeAppleM4A : NSLocalizedString(@"Apple MPEG-4 audio", @"UTI Type description for M4A"),
      @"com.adobe.photoshop-image" :
        NSLocalizedString(@"Adobe Photoshop document", @"UTI Type description for Photoshop"),
      [UTType typeWithFilenameExtension:@"kf"].
      identifier : NSLocalizedString(@"Keyframes File", @"UTI Type description for KF"),
      [UTType typeWithFilenameExtension:@"lottie"].
      identifier : NSLocalizedString(@"Lottie Animation", @"UTI Type description for Lottie"),
    };
  });

  NSString *description = [typesMap objectForKey:UTTypeIdentifier];
  if (description.length == 0) {
    description = NSLocalizedString(@"Document", @"Generic document type");
    DEReportWarning(@"Description not found for UTType %@", UTTypeIdentifier);
  }

  return description;
}

- (BOOL)isImage
{
  return self.UTTypeIdentifier ? [imageUTTypes() containsObject:(NSString *_Nonnull)self.UTTypeIdentifier] : NO;
}

- (BOOL)isVideo
{
  return self.UTTypeIdentifier ? [videoUTTypes() containsObject:(NSString *_Nonnull)self.UTTypeIdentifier] : NO;
}

- (BOOL)isSound
{
  return self.UTTypeIdentifier ? [soundUTTypes() containsObject:(NSString *_Nonnull)self.UTTypeIdentifier] : NO;
}

- (BOOL)isData
{
  return self.UTTypeIdentifier ? [dataUTTypes() containsObject:(NSString *_Nonnull)self.UTTypeIdentifier] : NO;
}

- (BOOL)isScript
{
  return self.UTTypeIdentifier ? [scriptUTTypes() containsObject:(NSString *_Nonnull)self.UTTypeIdentifier] : NO;
}

- (BOOL)isKeyframes
{
  return self.UTTypeIdentifier ? [keyframesUTTypes() containsObject:(NSString *_Nonnull)self.UTTypeIdentifier] : NO;
}

- (BOOL)isLottieAnimation
{
  return self.UTTypeIdentifier ? [lottieUTTypes() containsObject:(NSString *_Nonnull)self.UTTypeIdentifier] : NO;
}

- (BOOL)is3DModel
{
  return self.UTTypeIdentifier ? [model3DUTTypes() containsObject:(NSString *_Nonnull)self.UTTypeIdentifier] : NO;
}

@end
