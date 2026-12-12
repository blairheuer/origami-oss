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

#import "DEAssetTransferHandler.h"

#import <UniformTypeIdentifiers/UniformTypeIdentifiers.h>

#import <EditorUtils/NSURL+ContentTypes.h>
#import <Model/DEResourceInfo.h>
#import <Model/DEResourceInfo+Utils.h>

@implementation DEAssetTransferHandler

#pragma mark - Writing (Drag Source / Export)

+ (void)writeResources:(NSArray<DEResourceInfo *> *)resources toPasteboard:(NSPasteboard *)pasteboard
{
  if (!resources.count) {
    return;
  }

  NSArray<NSURL *> *fileURLs = [self fileURLsForResources:resources];
  if (!fileURLs.count) {
    return;
  }

  [pasteboard writeObjects:fileURLs];
  [DEResourceInfo writeResourceInfos:resources toPasteboard:pasteboard];
}

+ (NSArray<NSURL *> *)fileURLsForResources:(NSArray<DEResourceInfo *> *)resources
{
  NSMutableArray<NSURL *> *urls = [NSMutableArray arrayWithCapacity:resources.count];
  for (DEResourceInfo *resource in resources) {
    NSURL *fileURL = [resource URLForType:DEResourceInfoURLTypeFile];
    if (fileURL) {
      [urls addObject:fileURL];
    }
  }
  return urls;
}

#pragma mark - Reading (Import / Drop Target)

+ (NSArray<NSURL *> *)readFileURLsFromPasteboard:(NSPasteboard *)pasteboard
{
  NSArray<NSURL *> *fileURLs = [pasteboard readObjectsForClasses:@[ [NSURL class] ]
                                                         options:@{NSPasteboardURLReadingFileURLsOnlyKey : @YES}];
  if (fileURLs.count) {
    return fileURLs;
  }
  return @[];
}

+ (nullable NSArray<DEResourceInfo *> *)readResourceInfosFromPasteboard:(NSPasteboard *)pasteboard
{
  return [DEResourceInfo readResourceInfosFromPasteboard:pasteboard];
}

+ (BOOL)pasteboardContainsImportableAssets:(NSPasteboard *)pasteboard
{
  NSArray<NSURL *> *urls = [self readFileURLsFromPasteboard:pasteboard];
  for (NSURL *url in urls) {
    if ([self canImportURL:url]) {
      return YES;
    }
  }
  return NO;
}

#pragma mark - Validation

+ (BOOL)canImportURL:(NSURL *)url
{
  if (!url || !url.isFileURL) {
    return NO;
  }

  NSString *fileType = [url UTTypeIdentifier];
  UTType *urlUTType = [UTType typeWithIdentifier:fileType];
  if (!urlUTType) {
    return NO;
  }

  NSSet<UTType *> *importableTypes = [self importableUTTypes];
  for (UTType *type in importableTypes) {
    if ([urlUTType conformsToType:type]) {
      return YES;
    }
  }
  return NO;
}

+ (NSSet<UTType *> *)importableUTTypes
{
  static NSSet<UTType *> *importableTypes = nil;
  static dispatch_once_t onceToken;
  dispatch_once(&onceToken, ^{
    importableTypes = [NSSet setWithArray:@[
      UTTypeImage,
      UTTypeMovie,
      UTTypeAudio,
      UTTypeJSON,
      [UTType typeWithFilenameExtension:@"lottie"] ?: UTTypeJSON,
    ]];
  });
  return importableTypes;
}

@end
