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

#import "ZZArchive+DAdditions.h"

#import <DEReportObjC/DEReportObjC.h>
#import <Utils/NSArray+DAdditions.h>

@implementation ZZArchive (DAdditions)

- (nullable ZZArchiveEntry *)entryWithFileName:(NSString *)fileName
{
  return [self.entries de_firstObjectPassingTest:^BOOL(ZZArchiveEntry *obj, NSUInteger idx, BOOL *stop) {
    return [obj.fileName isEqualToString:fileName];
  }];
}

- (BOOL)extractTo:(NSURL *)directory
   createIfNeeded:(BOOL)createIfNeeded
      fileManager:(nullable NSFileManager *)fileManager
{
  fileManager = fileManager ?: NSFileManager.defaultManager;
  BOOL isDirectory = NO;
  if (![fileManager fileExistsAtPath:directory.relativePath isDirectory:&isDirectory] || !isDirectory) {
    if (createIfNeeded) {
      if (![fileManager createDirectoryAtURL:directory withIntermediateDirectories:YES attributes:nil error:nil]) {
        return NO;
      }
    } else {
      return NO;
    }
  }
  for (NSInteger i = 0; i < self.entries.count; ++i) {
    ZZArchiveEntry *entry = self.entries[i];
    if (entry.fileMode & S_IFDIR) {
      if (![fileManager createDirectoryAtURL:[directory URLByAppendingPathComponent:entry.fileName]
                 withIntermediateDirectories:YES
                                  attributes:nil
                                       error:nil]) {
        return NO;
      }
    } else {
      NSData *data = [entry newDataWithError:nil];
      if (!data) {
        return NO;
      }
      if (![data writeToURL:[directory URLByAppendingPathComponent:entry.fileName] atomically:YES]) {
        return NO;
      }
    }
  }
  return YES;
}

+ (BOOL)zipDirectory:(NSURL *)directory
           toZipFile:(NSURL *)toZipFile
            compress:(BOOL)compress
           withError:(NSError *_Nullable *_Nullable)error
{
  // Create a ZZArchive object which will create the .zip file from the directory.
  NSError *zipError = nil;
  ZZArchive *const zip = [[ZZArchive alloc] initWithURL:toZipFile
                                                options:@{ZZOpenOptionsCreateIfMissingKey : @YES}
                                                  error:&zipError];
  if (zipError || !zip) {
    if (error) {
      *error = zipError;
    }
    return NO;
  }

  // Recursively created a ZZArchiveEntry for each file within the directory.
  NSError *directoryContentsError = nil;
  NSArray<ZZArchiveEntry *> *const entries =
    [self _recursivelyGetArchiveEntriesFromDirectoryURL:directory
                                 parentPathInZipArchive:nil
                                               compress:compress
                                                  error:&directoryContentsError];
  if (directoryContentsError || entries.count == 0) {
    if (error) {
      *error = directoryContentsError;
    }
    return NO;
  }

  NSError *updateEntriesError = nil;
  const BOOL updated = [zip updateEntries:entries error:&updateEntriesError];
  if (!updated || updateEntriesError != nil) {
    if (error) {
      *error = updateEntriesError;
    }
    return NO;
  }

  return YES;
}

+ (NSArray<ZZArchiveEntry *> *)_recursivelyGetArchiveEntriesFromDirectoryURL:(NSURL *)directoryURL
                                                      parentPathInZipArchive:
                                                        (nullable NSString *const)parentPathInZipArchive
                                                                    compress:(BOOL)compress
                                                                       error:(NSError *_Nullable *_Nullable)error
{
  // Recursively look through all files recursively and create an array of @c ZZArchiveEntry objects.
  // Each entry can either be a file or the folder that contains it.
  // If the entry is a file, the @c fileName property is the complete path of the file.
  NSString *const directoryPath = [directoryURL path];
  if (!directoryPath) {
    if (error) {
      NSString *const formattedFailureReason =
        [NSString stringWithFormat:@"Could not construct path from directory at URL: %@", directoryURL];
      NSString *const failureReason = NSLocalizedString(formattedFailureReason, nil);
      *error = [NSError errorWithDomain:@"com.facebook.origami.error"
                                   code:0
                               userInfo:@{
                                 NSLocalizedDescriptionKey : NSLocalizedString(@"Invalid URL path", nil),
                                 NSLocalizedFailureReasonErrorKey : failureReason
                               }];
    }
    return @[];
  }

  NSError *directoryContentsError = nil;
  NSArray<NSString *> *const directoryContents =
    [[NSFileManager defaultManager] contentsOfDirectoryAtPath:directoryPath error:&directoryContentsError];

  if (directoryContentsError || directoryContents.count == 0) {
    if (error) {
      *error = directoryContentsError;
    }
    return @[];
  }

  NSMutableArray<ZZArchiveEntry *> *const entries = [NSMutableArray new];

  for (NSString *const fileOrDirectoryName in directoryContents) {
    NSURL *const constructedFileOrDirectoryURL = [directoryURL URLByAppendingPathComponent:fileOrDirectoryName];
    NSError *resourceReachableError = nil;
    if (![constructedFileOrDirectoryURL checkResourceIsReachableAndReturnError:&resourceReachableError]) {
      if (error) {
        *error = resourceReachableError;
      }
      continue;
    }

    // Build the path relative to the zip archive that we will keep passing down recursively.
    NSString *const pathInZipArchive = parentPathInZipArchive
      ? [parentPathInZipArchive stringByAppendingPathComponent:fileOrDirectoryName]
      : fileOrDirectoryName;

    if (constructedFileOrDirectoryURL.hasDirectoryPath) {
      // This is a directory, we need to create a special ZZArchiveEntry for this.
      // Then recursively look for all nested files within this directory.

      ZZArchiveEntry *const directoryEntry = [ZZArchiveEntry archiveEntryWithDirectoryName:pathInZipArchive];

      NSError *nestedDirectoryError = nil;
      NSArray<ZZArchiveEntry *> *const nestedEntries =
        [self _recursivelyGetArchiveEntriesFromDirectoryURL:constructedFileOrDirectoryURL
                                     parentPathInZipArchive:pathInZipArchive
                                                   compress:compress
                                                      error:&nestedDirectoryError];

      if (nestedDirectoryError || !nestedEntries) {
        if (error) {
          *error = nestedDirectoryError;
        }
        return nil;
      }

      [entries addObjectsFromArray:nestedEntries];
      [entries addObject:directoryEntry];
    } else {
      // This is a single file. Create a ZZArchiveEntry.
      __block NSError *dataConversionError = nil;

      ZZArchiveEntry *const fileEntry = [ZZArchiveEntry
        archiveEntryWithFileName:pathInZipArchive
                        compress:compress
                       dataBlock:^NSData *_Nullable(NSError *_Nullable __autoreleasing *_Nullable err) {
                         NSData *const data = [NSData dataWithContentsOfURL:constructedFileOrDirectoryURL
                                                                    options:0
                                                                      error:&dataConversionError];
                         if (dataConversionError || !data) {
                           DECReportMustFix(@"Error converting to file at path: %@. Error description: %@",
                                            pathInZipArchive,
                                            dataConversionError);
                         }

                         return data;
                       }];

      if (dataConversionError) {
        if (error) {
          *error = dataConversionError;
        }
        return nil;
      }

      [entries addObject:fileEntry];
    }
  }

  return entries;
}

@end
