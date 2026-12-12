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

#import "DZipDocument.h"

#import <Common/ZZArchive+DAdditions.h>

#import "DDocument.h"
#import "DDocument+Subclass.h"

NS_ASSUME_NONNULL_BEGIN

@implementation DZipDocument {
  ZZArchive *_archive;
  NSString *_documentPrefixInZip;
}

// nil == not found, @"" = graph at root, @"anything.diamond" => doc is there
+ (nullable NSString *)prefixOfDiamondFileInZip:(ZZArchive *)archive
{
  ZZArchiveEntry *graphEntry = [archive entryWithFileName:DDocumentGraphPath];
  // If the zip contains a diamond file at the root, we're done
  if (graphEntry) {
    return @"";
  }
  // If there is a graph, we're done
  NSString *foundEntry;
  for (ZZArchiveEntry *e in archive.entries) {
    // Only look in the root for the .diamond file
    NSString *base = e.fileName.pathComponents.firstObject;
    if ([base.pathExtension isEqualToString:@"diamond"]) {
      foundEntry = [base stringByAppendingString:@"/"];
    }
  }

  return foundEntry;
}

- (__nullable instancetype)initWithContentsOfURL:(NSURL *)url
                                        fileType:(nonnull NSString *)fileType
                                           error:(NSError **)outError
{
  self = [self init];
  if (!self) {
    return nil;
  }

  if (!url) {
    return nil;
  }

  ZZArchive *archive = [ZZArchive archiveWithURL:url error:outError];
  if (!archive) {
    return nil;
  }

  NSString *documentPrefixInZip = [DZipDocument prefixOfDiamondFileInZip:archive];
  if (!documentPrefixInZip) {
    if (outError) {
      *outError = [NSError errorWithDomain:DDocumentErrorDomain code:DDocumentErrorNoGraph userInfo:nil];
    }
    return nil;
  }

  // Convert entries into filenames within diamond bundle
  NSMutableSet *filenames = [NSMutableSet set];
  for (ZZArchiveEntry *entry in archive.entries) {
    NSString *entryName = entry.fileName;
    NSString *fileName;
    if (documentPrefixInZip.length > 0) { // How avoid dirs crashing us?
      if ([entryName hasPrefix:documentPrefixInZip]) {
        // Strip off prefix
        fileName = [entryName substringFromIndex:documentPrefixInZip.length];
      }
    } else {
      fileName = entryName;
    }
    if (fileName.length > 0) {
      [filenames addObject:fileName];
    }
  }
  self.filenames = filenames;

  _archive = archive;
  _documentPrefixInZip = [documentPrefixInZip copy];

  if (![self _setupDocumentInfoWithError:outError]) {
    return nil;
  }

  return self;
}

- (NSData *)readDataForFilename:(NSString *)relativePath error:(NSError **)outError
{
  ZZArchiveEntry *e = [_archive entryWithFileName:[self fileNameForInputPath:relativePath]];
  return [e newDataWithError:outError];
}

- (NSInputStream *)inputStreamForFilename:(NSString *)relativePath error:(NSError **)outError
{
  ZZArchiveEntry *e = [_archive entryWithFileName:[self fileNameForInputPath:relativePath]];
  return [e newStreamWithError:outError];
}

- (nullable NSURL *)urlForFilename:(NSString *)relativePath error:(NSError **)outError
{
  return nil;
}

- (void)writeDiamondToTempURL:(void (^)(NSURL *_Nullable location, NSError *_Nullable error))completion
{
  NSURL *tempURL = [self.class randomTempURLForWriting];
  dispatch_async(dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0), ^{
    NSError *e;
    if ([self writeDiamondBundleToURL:tempURL error:&e]) {
      completion(tempURL, nil);
    } else {
      completion(nil, e);
    }
  });
}

- (BOOL)writeDiamondBundleToURL:(NSURL *)bundleURL error:(NSError **)outError
{
  if (!bundleURL) {
    return NO;
  }

  NSFileManager *fs = [NSFileManager defaultManager];

  // Make sure destination exists
  if (![fs createDirectoryAtURL:bundleURL withIntermediateDirectories:NO attributes:nil error:outError]) {
    return NO;
  }

  for (ZZArchiveEntry *entry in _archive.entries) {
    NSString *destFilename = entry.fileName;

    // Only going to write the files inside the diamond file, if specified.
    if (_documentPrefixInZip.length > 0) {
      // If the file does not start with the document prefix or is the document prefix, skip.
      NSRange prefix = [destFilename rangeOfString:_documentPrefixInZip];
      if (prefix.location != 0 || prefix.length == destFilename.length) {
        continue;
      }

      // Remove document prefix from filename.
      destFilename = [destFilename substringFromIndex:prefix.length];
    }

    // Determine where to write the file/directory
    NSURL *dest = [bundleURL URLByAppendingPathComponent:destFilename];
    // Security: protect against "../" entries in zip files by standardizing URL
    dest = [dest URLByStandardizingPath];

    // Make sure that we would be writing into the bundle.
    if (![dest.path hasPrefix:bundleURL.path]) {
      if (outError) {
        NSString *errStr = [NSString
          stringWithFormat:NSLocalizedString(@"Document contains an invalid zip path %@", @"document loading error"),
                           entry.fileName];
        *outError = [NSError errorWithDomain:DDocumentErrorDomain
                                        code:DDocumentErrorInternal
                                    userInfo:@{NSLocalizedFailureReasonErrorKey : errStr}];
      }
      return NO;
    }

    // Determine if this is a directory; we will not try to write data for directories, just
    // make sure they exist.
    BOOL isDirectory = [destFilename hasSuffix:@"/"];

    // We either need to make sure that the parent directory exists or this exists, if it is
    // a directory. We are ignoring the result here because the directory could have been
    // created already by a file contained within it.
    NSURL *directoryToCreate = isDirectory ? dest : [dest URLByDeletingLastPathComponent];
    [fs createDirectoryAtURL:directoryToCreate withIntermediateDirectories:YES attributes:nil error:nil];

    // If this was a directory, then we won't have any data to write and are done here.
    if (isDirectory) {
      continue;
    }

    // TODO(13492151): make this more efficent by streaming data from zip file to standalone file
    NSData *data = [entry newDataWithError:outError];
    if (!data) {
      if (outError) {
        NSString *errStr = [NSString
          stringWithFormat:NSLocalizedString(@"Document contains an invalid zip path %@", @"document loading error"),
                           entry.fileName];
        *outError = [NSError errorWithDomain:DDocumentErrorDomain
                                        code:DDocumentErrorInternal
                                    userInfo:@{NSLocalizedFailureReasonErrorKey : errStr}];
      }
      return NO;
    }

    // Actually write the data to the file.
    if (![data writeToURL:dest options:0 error:outError]) {
      return NO;
    }
  }

  return YES;
}

#pragma mark - Write API

- (void)_setupAfterInitWithSerialized
{
  // Write more compatible files that contain eg "My Document.diamond/graph" to retain compatibility with Viewer
  NSString *const preferredFilename = self.preferredFilename ?: @"Untitled";
  _documentPrefixInZip =
    [[preferredFilename stringByDeletingPathExtension] stringByAppendingPathExtension:DDocumentBundleExtension];
}

- (NSString *)fileNameForInputPath:(NSString *)path
{
  return [_documentPrefixInZip stringByAppendingPathComponent:path];
}

- (void)_addEntry:(ZZArchiveEntry *)entry
{
  if ([entry.fileName isEqualToString:DDocumentGraphPath]) {
  }
}

- (void)addFileData:(NSData *)data
  isAlreadyCompressed:(BOOL)alreadyCompressed
             withPath:(NSString *)path
        toSaveContext:(id)context
{
  ZZArchiveEntry *e =
    [ZZArchiveEntry archiveEntryWithFileName:[self fileNameForInputPath:path]
                                    compress:NO
                                   dataBlock:^NSData *_Nullable(NSError *_Nullable __autoreleasing *_Nullable err) {
                                     return data;
                                   }];
  [context addObject:e];
}

- (BOOL)addFileContents:(NSURL *)originalFileURL
    isAlreadyCompressed:(BOOL)alreadyCompressed
               withPath:(NSString *)path
          toSaveContext:(id)context
                  error:(NSError *_Nullable __autoreleasing *_Nullable)outError
{
  // TODO (13492151): stream file contents from file into here
  ZZArchiveEntry *e =
    [ZZArchiveEntry archiveEntryWithFileName:[self fileNameForInputPath:path]
                                    compress:!alreadyCompressed
                                   dataBlock:^NSData *_Nullable(NSError *_Nullable __autoreleasing *_Nullable err) {
                                     return [NSData dataWithContentsOfURL:originalFileURL options:0 error:err];
                                   }];
  if (e) {
    [context addObject:e];
  }

  return e != nil;
}

- (id)beginSaveToURL:(NSURL *)saveURL error:(NSError **)outError
{
  return [NSMutableArray array];
}

- (BOOL)completeSave:(id)result toURL:(NSURL *)saveURL error:(NSError **)outError
{
  ZZArchive *a = [[ZZArchive alloc] initWithURL:saveURL
                                        options:@{ZZOpenOptionsCreateIfMissingKey : @YES}
                                          error:outError];
  return [a updateEntries:(NSMutableArray *)result error:outError];
}

@end

NS_ASSUME_NONNULL_END
