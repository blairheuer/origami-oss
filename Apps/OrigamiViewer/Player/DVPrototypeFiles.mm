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

#import "DVPrototypeFiles.h"

#import <string>

#import <Common/DDocument.h>
#import <Common/NSURL+OrigamiDocument.h>
#import <Common/ZZArchive+DAdditions.h>
#import <Renderer/DRPreview.h>
#import <RendererBase/DRImage.h>
#import <Utils/NSURL+TempDirectory.h>
#import <diamond/zip/unzip_utils.h>

NS_ASSUME_NONNULL_BEGIN

static NSString *const DVPrototypeFilesErrorDomain = @"DVPrototypeFilesErrorDomain";

static NSError *DVError(NSString *description)
{
  return [NSError errorWithDomain:DVPrototypeFilesErrorDomain
                             code:1
                         userInfo:@ {NSLocalizedDescriptionKey : description}];
}

static BOOL DVIsPrototypeExtension(NSString *extension)
{
  return [extension isEqualToString:DDocumentBundleExtension] || [extension isEqualToString:DDocumentOrigamiExtension];
}

@implementation DVPrototypeFiles

+ (nullable NSURL *)shareableURLForPrototypeAtURL:(NSURL *)url error:(NSError *_Nullable *_Nullable)error
{
  if (![url.pathExtension isEqualToString:DDocumentBundleExtension]) {
    return url;
  }
  NSURL *const directory = [NSURL randomTempDirWithError:error];
  if (directory == nil) {
    return nil;
  }
  NSURL *const zipURL =
    [directory URLByAppendingPathComponent:[url.lastPathComponent.stringByDeletingPathExtension
                                             stringByAppendingPathExtension:DDocumentOrigamiExtension]];
  if (![ZZArchive zipDirectory:url toZipFile:zipURL compress:YES withError:error]) {
    return nil;
  }
  return zipURL;
}

+ (nullable NSArray<NSURL *> *)extractPrototypesFromArchiveAtURL:(NSURL *)archiveURL
                                                     toDirectory:(NSURL *)directory
                                                           error:(NSError *_Nullable *_Nullable)error
{
  NSURL *const temp = [NSURL randomTempDirWithError:error];
  if (temp == nil) {
    return nil;
  }
  if (!diamond::zip::extractToPath(archiveURL.path.UTF8String, temp.path.UTF8String)) {
    if (error) {
      *error = DVError(NSLocalizedString(@"The archive could not be opened.", nil));
    }
    return nil;
  }

  NSFileManager *const fileManager = [NSFileManager defaultManager];
  NSMutableArray<NSURL *> *const found = [NSMutableArray array];
  if ([fileManager fileExistsAtPath:[temp URLByAppendingPathComponent:DDocumentGraphPath].path]) {
    // The archive itself is a zipped bundle.
    NSURL *const destination =
      [directory URLByAppendingPathComponent:[archiveURL.lastPathComponent.stringByDeletingPathExtension
                                               stringByAppendingPathExtension:DDocumentBundleExtension]];
    return [self _moveItems:@[ temp ] toDestinations:@[ destination ] error:error];
  }

  // Prototypes at the top level or one folder down (a zipped folder of prototypes).
  NSArray<NSURL *> *const top = [fileManager contentsOfDirectoryAtURL:temp
                                           includingPropertiesForKeys:nil
                                                              options:NSDirectoryEnumerationSkipsHiddenFiles
                                                                error:nil]
    ?: @[];
  for (NSURL *item in top) {
    if (DVIsPrototypeExtension(item.pathExtension)) {
      [found addObject:item];
      continue;
    }
    for (NSURL *child in [fileManager contentsOfDirectoryAtURL:item
                                    includingPropertiesForKeys:nil
                                                       options:NSDirectoryEnumerationSkipsHiddenFiles
                                                         error:nil]) {
      if (DVIsPrototypeExtension(child.pathExtension)) {
        [found addObject:child];
      }
    }
  }
  if (found.count == 0) {
    if (error) {
      *error = DVError(NSLocalizedString(@"The archive contains no Origami prototypes.", nil));
    }
    [fileManager removeItemAtURL:temp error:nil];
    return nil;
  }
  NSMutableArray<NSURL *> *const destinations = [NSMutableArray arrayWithCapacity:found.count];
  for (NSURL *item in found) {
    [destinations addObject:[directory URLByAppendingPathComponent:item.lastPathComponent]];
  }
  NSArray<NSURL *> *const moved = [self _moveItems:found toDestinations:destinations error:error];
  [fileManager removeItemAtURL:temp error:nil];
  return moved;
}

+ (nullable NSArray<NSURL *> *)_moveItems:(NSArray<NSURL *> *)items
                           toDestinations:(NSArray<NSURL *> *)destinations
                                    error:(NSError *_Nullable *_Nullable)error
{
  NSFileManager *const fileManager = [NSFileManager defaultManager];
  for (NSUInteger i = 0; i < items.count; i++) {
    [fileManager removeItemAtURL:destinations[i] error:nil];
    if (![fileManager moveItemAtURL:items[i] toURL:destinations[i] error:error]) {
      return nil;
    }
  }
  return destinations;
}

+ (nullable UIImage *)storedPreviewImageForPrototypeAtURL:(NSURL *)url
{
  if ([url.pathExtension isEqualToString:DDocumentBundleExtension]) {
    return [UIImage imageWithContentsOfFile:[url URLByAppendingPathComponent:DDocumentInfoPreviewImagePath].path];
  }
  DDocument *const document = [[DDocument alloc] initWithContentsOfURL:url fileType:DOrigamiDocumentType error:nil];
  NSInputStream *const stream = [document inputStreamForFilename:DDocumentInfoPreviewImagePath error:nil];
  if (stream == nil) {
    return nil;
  }
  NSMutableData *const data = [NSMutableData data];
  uint8_t buffer[16384];
  [stream open];
  NSInteger read = 0;
  while ((read = [stream read:buffer maxLength:sizeof(buffer)]) > 0) {
    [data appendBytes:buffer length:static_cast<NSUInteger>(read)];
  }
  [stream close];
  return data.length ? [UIImage imageWithData:data] : nil;
}

+ (void)renderPreviewImageForPrototypeAtURL:(NSURL *)url completion:(void (^)(UIImage *_Nullable image))completion
{
  // The preview renderer reads `.diamond` bundles; unzip a `.origami` file first.
  BOOL isTemporary = NO;
  NSURL *const bundleURL = [url origamiFileURL:&isTemporary error:nil];
  if (bundleURL == nil) {
    completion(nil);
    return;
  }
  [DRPreview previewWithURL:bundleURL
                      queue:dispatch_get_global_queue(QOS_CLASS_UTILITY, 0)
                 completion:^(DRImage *_Nullable image) {
                   if (isTemporary) {
                     [[NSFileManager defaultManager] removeItemAtURL:bundleURL error:nil];
                   }
                   dispatch_async(dispatch_get_main_queue(), ^{
                     completion(image);
                   });
                 }];
}

@end

NS_ASSUME_NONNULL_END
