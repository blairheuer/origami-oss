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

#import "NSBundle+ImageLoading.h"

#import <DEReportObjC/DEReportObjC.h>
#import <DesktopUIUtils/NSImage+DecodedImage.h>

NS_ASSUME_NONNULL_BEGIN

@implementation NSBundle (ImageLoading)

+ (nonnull NSCache *)__dim_imageCache
{
  static NSCache *layerIconCache;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    layerIconCache = [NSCache new];
  });
  return layerIconCache;
}

- (nullable NSImage *)cachedImageNamed:(nonnull NSString *)imageName
{
  NSImage *image = [[self.class __dim_imageCache] objectForKey:imageName];
  if (!image) {
    image = [self imageForResource:imageName];
    if (image != nil) {
      [[self.class __dim_imageCache] setObject:image forKey:imageName];
    }
  }
  return image;
}

@end

@implementation NSObject (BundleImageLoading)

+ (NSImage *)bundleImageNamed:(nonnull NSString *)imageName
{
  NSImage *const found = [[NSBundle bundleForClass:self] cachedImageNamed:imageName];
  if (found) {
    return found;
  }
  // Log the image name we couldn't find
  NSString *const msg = [NSString stringWithFormat:@"Failed to find bundle image %@ from -bundleImageNamed", imageName];
  DEReportMustFix(@"%@", msg);
  // If we didn't find any image we should log and also return an non-null error image
  // This will help people using the app to identify any missing assets and allows us
  // to skip null checks for APIs that expect nonnull images (finding in the bundle could return nil)
  static NSImage *errorImage = nil;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    errorImage = [NSImage de_placeholderImageWithSize: {16, 16} scale:2.];
  });
  return errorImage;
}

NS_ASSUME_NONNULL_END

@end
