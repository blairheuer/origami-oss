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

#import "DEQuickLookPreviewMediaResolver.h"

#import <zlib.h>

static NSString *const DEQuickLookDiamondExtension = @"diamond";
static NSString *const DEQuickLookOrigamiExtension = @"origami";
static NSString *const DEQuickLookInfoPath = @"info.json";
static NSString *const DEQuickLookPreviewImagePath = @"preview.png";
static NSString *const DEQuickLookPreviewVideoPathKey = @"previewVideoPath";
static NSString *const DEQuickLookPreviewVideoPathPrefix = @"preview-video";

static uint16_t DEReadUInt16(NSData *data, NSUInteger offset)
{
  const uint8_t *bytes = data.bytes;
  return (uint16_t)(bytes[offset] | (bytes[offset + 1] << 8));
}

static uint32_t DEReadUInt32(NSData *data, NSUInteger offset)
{
  const uint8_t *bytes = data.bytes;
  return (uint32_t)(bytes[offset] | (bytes[offset + 1] << 8) | (bytes[offset + 2] << 16) | (bytes[offset + 3] << 24));
}

static BOOL DEFilenameIsPreviewVideo(NSString *filename)
{
  return filename.pathExtension.length > 0 &&
    [filename.stringByDeletingPathExtension isEqualToString:DEQuickLookPreviewVideoPathPrefix];
}

@interface DEQuickLookZipEntry : NSObject

@property (nonatomic, readwrite, copy) NSString *path;
@property (nonatomic, readwrite, assign) uint16_t compressionMethod;
@property (nonatomic, readwrite, assign) uint32_t compressedSize;
@property (nonatomic, readwrite, assign) uint32_t uncompressedSize;
@property (nonatomic, readwrite, assign) uint32_t localHeaderOffset;

@end

@implementation DEQuickLookZipEntry
@end

@implementation DEQuickLookPreviewMediaResolver

+ (NSURL *)preferredPreviewMediaURLForDocumentURL:(NSURL *)documentURL
{
  NSString *pathExtension = documentURL.pathExtension.lowercaseString;
  if ([pathExtension isEqualToString:DEQuickLookDiamondExtension]) {
    return [self _preferredPreviewMediaURLForDiamondURL:documentURL];
  }
  if ([pathExtension isEqualToString:DEQuickLookOrigamiExtension]) {
    return [self _preferredPreviewMediaURLForOrigamiURL:documentURL];
  }
  return nil;
}

+ (NSURL *)_preferredPreviewMediaURLForDiamondURL:(NSURL *)documentURL
{
  NSFileManager *fileManager = [NSFileManager defaultManager];
  NSDictionary *info = [self _infoDictionaryAtURL:[documentURL URLByAppendingPathComponent:DEQuickLookInfoPath]];
  NSString *previewVideoPath =
    [info[DEQuickLookPreviewVideoPathKey] isKindOfClass:NSString.class] ? info[DEQuickLookPreviewVideoPathKey] : nil;

  if (previewVideoPath.length > 0) {
    NSURL *previewVideoURL = [documentURL URLByAppendingPathComponent:previewVideoPath];
    NSString *path = previewVideoURL.path;
    if (path && [fileManager fileExistsAtPath:path]) {
      return previewVideoURL;
    }
  }

  NSArray<NSURL *> *fileURLs = [fileManager contentsOfDirectoryAtURL:documentURL
                                          includingPropertiesForKeys:nil
                                                             options:NSDirectoryEnumerationSkipsHiddenFiles
                                                               error:nil];
  for (NSURL *fileURL in [fileURLs sortedArrayUsingComparator:^NSComparisonResult(NSURL *firstURL, NSURL *secondURL) {
         return [firstURL.lastPathComponent ?: @"" compare:secondURL.lastPathComponent ?: @""];
       }]) {
    if (DEFilenameIsPreviewVideo(fileURL.lastPathComponent)) {
      return fileURL;
    }
  }

  NSURL *previewImageURL = [documentURL URLByAppendingPathComponent:DEQuickLookPreviewImagePath];
  NSString *previewImagePath = previewImageURL.path;
  return previewImagePath && [fileManager fileExistsAtPath:previewImagePath] ? previewImageURL : nil;
}

+ (NSURL *)_preferredPreviewMediaURLForOrigamiURL:(NSURL *)documentURL
{
  NSData *zipData = [NSData dataWithContentsOfURL:documentURL options:NSDataReadingMappedIfSafe error:nil];
  NSArray<DEQuickLookZipEntry *> *entries = [self _zipEntriesForData:zipData];
  if (entries.count == 0) {
    return nil;
  }

  DEQuickLookZipEntry *infoEntry = [self _documentInfoEntryInZipEntries:entries];
  NSDictionary *info = [self _infoDictionaryWithZipEntry:infoEntry zipData:zipData];
  NSString *previewVideoPath =
    [info[DEQuickLookPreviewVideoPathKey] isKindOfClass:NSString.class] ? info[DEQuickLookPreviewVideoPathKey] : nil;
  NSString *infoDirectory = infoEntry.path.stringByDeletingLastPathComponent;

  DEQuickLookZipEntry *previewEntry = [self _previewVideoEntryWithPath:previewVideoPath
                                                         infoDirectory:infoDirectory
                                                               entries:entries];
  if (!previewEntry) {
    previewEntry = [self _firstPreviewVideoEntryInZipEntries:entries];
  }
  if (!previewEntry) {
    previewEntry = [self _previewImageEntryWithInfoDirectory:infoDirectory entries:entries];
  }
  if (!previewEntry) {
    return nil;
  }

  NSData *previewData = [self _dataForZipEntry:previewEntry zipData:zipData];
  if (!previewData) {
    return nil;
  }

  NSURL *tempDirectoryURL = [[NSURL fileURLWithPath:NSTemporaryDirectory()]
    URLByAppendingPathComponent:NSProcessInfo.processInfo.globallyUniqueString];
  if (![[NSFileManager defaultManager] createDirectoryAtURL:tempDirectoryURL
                                withIntermediateDirectories:YES
                                                 attributes:nil
                                                      error:nil]) {
    return nil;
  }

  NSURL *previewURL = [tempDirectoryURL URLByAppendingPathComponent:previewEntry.path.lastPathComponent];
  return [previewData writeToURL:previewURL options:NSDataWritingAtomic error:nil] ? previewURL : nil;
}

+ (NSDictionary *)_infoDictionaryAtURL:(NSURL *)infoURL
{
  NSData *infoData = [NSData dataWithContentsOfURL:infoURL options:NSDataReadingMappedIfSafe error:nil];
  if (!infoData) {
    return nil;
  }
  id info = [NSJSONSerialization JSONObjectWithData:infoData options:0 error:nil];
  return [info isKindOfClass:NSDictionary.class] ? info : nil;
}

+ (NSDictionary *)_infoDictionaryWithZipEntry:(DEQuickLookZipEntry *)infoEntry zipData:(NSData *)zipData
{
  NSData *infoData = [self _dataForZipEntry:infoEntry zipData:zipData];
  if (!infoData) {
    return nil;
  }
  id info = [NSJSONSerialization JSONObjectWithData:infoData options:0 error:nil];
  return [info isKindOfClass:NSDictionary.class] ? info : nil;
}

+ (DEQuickLookZipEntry *)_documentInfoEntryInZipEntries:(NSArray<DEQuickLookZipEntry *> *)entries
{
  for (DEQuickLookZipEntry *entry in entries) {
    if ([entry.path isEqualToString:DEQuickLookInfoPath] ||
        [entry.path.lastPathComponent isEqualToString:DEQuickLookInfoPath]) {
      if (![entry.path hasSuffix:@"/system/info.json"]) {
        return entry;
      }
    }
  }
  return nil;
}

+ (DEQuickLookZipEntry *)_previewVideoEntryWithPath:(NSString *)previewVideoPath
                                      infoDirectory:(NSString *)infoDirectory
                                            entries:(NSArray<DEQuickLookZipEntry *> *)entries
{
  if (previewVideoPath.length == 0) {
    return nil;
  }

  NSString *fullPreviewVideoPath =
    infoDirectory.length > 0 ? [infoDirectory stringByAppendingPathComponent:previewVideoPath] : previewVideoPath;
  for (DEQuickLookZipEntry *entry in entries) {
    if ([entry.path isEqualToString:fullPreviewVideoPath] || [entry.path isEqualToString:previewVideoPath]) {
      return entry;
    }
  }
  return nil;
}

+ (DEQuickLookZipEntry *)_firstPreviewVideoEntryInZipEntries:(NSArray<DEQuickLookZipEntry *> *)entries
{
  for (DEQuickLookZipEntry *entry in entries) {
    if (DEFilenameIsPreviewVideo(entry.path.lastPathComponent)) {
      return entry;
    }
  }
  return nil;
}

+ (DEQuickLookZipEntry *)_previewImageEntryWithInfoDirectory:(NSString *)infoDirectory
                                                     entries:(NSArray<DEQuickLookZipEntry *> *)entries
{
  NSString *fullPreviewImagePath = infoDirectory.length > 0
    ? [infoDirectory stringByAppendingPathComponent:DEQuickLookPreviewImagePath]
    : DEQuickLookPreviewImagePath;
  for (DEQuickLookZipEntry *entry in entries) {
    if ([entry.path isEqualToString:fullPreviewImagePath] || [entry.path isEqualToString:DEQuickLookPreviewImagePath]) {
      return entry;
    }
  }
  return nil;
}

+ (NSArray<DEQuickLookZipEntry *> *)_zipEntriesForData:(NSData *)zipData
{
  if (zipData.length < 22) {
    return @[];
  }

  const uint32_t endOfCentralDirectorySignature = 0x06054b50;
  NSUInteger minimumOffset = zipData.length > UINT16_MAX + 22 ? zipData.length - UINT16_MAX - 22 : 0;
  NSUInteger endOfCentralDirectoryOffset = NSNotFound;
  for (NSUInteger offset = zipData.length - 22; offset >= minimumOffset; offset--) {
    if (DEReadUInt32(zipData, offset) == endOfCentralDirectorySignature) {
      endOfCentralDirectoryOffset = offset;
      break;
    }
    if (offset == 0) {
      break;
    }
  }
  if (endOfCentralDirectoryOffset == NSNotFound) {
    return @[];
  }

  uint16_t entryCount = DEReadUInt16(zipData, endOfCentralDirectoryOffset + 10);
  uint32_t centralDirectoryOffset = DEReadUInt32(zipData, endOfCentralDirectoryOffset + 16);
  NSMutableArray<DEQuickLookZipEntry *> *entries = [NSMutableArray arrayWithCapacity:entryCount];
  NSUInteger offset = centralDirectoryOffset;
  for (NSUInteger index = 0; index < entryCount && offset + 46 <= zipData.length; index++) {
    if (DEReadUInt32(zipData, offset) != 0x02014b50) {
      break;
    }

    uint16_t filenameLength = DEReadUInt16(zipData, offset + 28);
    uint16_t extraLength = DEReadUInt16(zipData, offset + 30);
    uint16_t commentLength = DEReadUInt16(zipData, offset + 32);
    if (offset + 46 + filenameLength + extraLength + commentLength > zipData.length) {
      break;
    }

    NSData *filenameData = [zipData subdataWithRange:NSMakeRange(offset + 46, filenameLength)];
    NSString *filename = [[NSString alloc] initWithData:filenameData encoding:NSUTF8StringEncoding];
    if (filename.length > 0 && ![filename hasSuffix:@"/"]) {
      DEQuickLookZipEntry *entry = [DEQuickLookZipEntry new];
      entry.path = filename;
      entry.compressionMethod = DEReadUInt16(zipData, offset + 10);
      entry.compressedSize = DEReadUInt32(zipData, offset + 20);
      entry.uncompressedSize = DEReadUInt32(zipData, offset + 24);
      entry.localHeaderOffset = DEReadUInt32(zipData, offset + 42);
      [entries addObject:entry];
    }

    offset += 46 + filenameLength + extraLength + commentLength;
  }

  return [entries
    sortedArrayUsingComparator:^NSComparisonResult(DEQuickLookZipEntry *firstEntry, DEQuickLookZipEntry *secondEntry) {
      return [firstEntry.path compare:secondEntry.path];
    }];
}

+ (NSData *)_dataForZipEntry:(DEQuickLookZipEntry *)entry zipData:(NSData *)zipData
{
  if (!entry || entry.localHeaderOffset + 30 > zipData.length ||
      DEReadUInt32(zipData, entry.localHeaderOffset) != 0x04034b50) {
    return nil;
  }

  uint16_t filenameLength = DEReadUInt16(zipData, entry.localHeaderOffset + 26);
  uint16_t extraLength = DEReadUInt16(zipData, entry.localHeaderOffset + 28);
  NSUInteger dataOffset = entry.localHeaderOffset + 30 + filenameLength + extraLength;
  if (dataOffset + entry.compressedSize > zipData.length) {
    return nil;
  }

  NSData *compressedData = [zipData subdataWithRange:NSMakeRange(dataOffset, entry.compressedSize)];
  if (entry.compressionMethod == 0) {
    return compressedData;
  }
  if (entry.compressionMethod != 8) {
    return nil;
  }

  NSMutableData *uncompressedData = [NSMutableData dataWithLength:entry.uncompressedSize];
  z_stream stream = {};
  stream.next_in = (Bytef *)compressedData.bytes;
  stream.avail_in = (uInt)compressedData.length;
  stream.next_out = (Bytef *)uncompressedData.mutableBytes;
  stream.avail_out = (uInt)uncompressedData.length;

  if (inflateInit2(&stream, -MAX_WBITS) != Z_OK) {
    return nil;
  }
  int result = inflate(&stream, Z_FINISH);
  inflateEnd(&stream);

  return result == Z_STREAM_END ? uncompressedData : nil;
}

@end
