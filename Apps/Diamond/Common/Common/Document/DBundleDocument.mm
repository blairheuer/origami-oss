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

#import "DBundleDocument.h"

#import <Common/DDocumentSystemInfoModel.h>
#import <DEReportObjC/DEReportObjC.h>
#import <Utils/NSFileWrapper+PathDictionary.h>

#import "DDocument+Subclass.h"

@implementation DBundleDocument {
  NSURL *_baseURL;
}

- (NSData *)readDataForFilename:(NSString *)relativePath error:(NSError **)outError
{
  NSURL *relativeURL = [_baseURL URLByAppendingPathComponent:relativePath];
  return [NSData dataWithContentsOfURL:relativeURL options:0 error:outError];
}

- (NSInputStream *)inputStreamForFilename:(NSString *)relativePath error:(NSError **)outError
{
  NSURL *relativeURL = [_baseURL URLByAppendingPathComponent:relativePath];
  return [NSInputStream inputStreamWithURL:relativeURL];
}

- (NSURL *)urlForFilename:(NSString *)relativePath error:(NSError **)outError
{
  return [_baseURL URLByAppendingPathComponent:relativePath];
}

// Just checks for basic file presence, doesn't open in engine
- (nullable instancetype)initWithContentsOfURL:(NSURL *)url
                                      fileType:(nonnull NSString *)fileType
                                         error:(NSError **)outError
{
  self = [super init];
  if (!self) {
    return nil;
  }

  if (!url) {
    return nil;
  }

  _baseURL = url;
  _fileWrapper = [[NSFileWrapper alloc] initWithURL:url options:0 error:outError];

  NSDictionary *pathsDict = [_fileWrapper recursiveTransformToPathsWithBaseURL:url];

  self.filenames = [NSSet setWithArray:pathsDict.allKeys];

  [self _setupSystemInfoWithError:outError];
  if (![self _setupDocumentInfoWithError:outError]) {
    return nil;
  }

  return self;
}

- (BOOL)writeDiamondBundleToURL:(NSURL *)url error:(NSError **)error
{
  return [[NSFileManager defaultManager] copyItemAtURL:_baseURL toURL:url error:error];
}

#pragma mark - Writing

// Our context object is a flat mutable dict (NSString => NSFileWrapper)
// In completeSave we reconstruct the recursive context
- (id)beginSaveToURL:(NSURL *)saveURL error:(NSError **)outError
{
  return [NSMutableDictionary dictionary];
}

- (void)addFileData:(NSData *)data
  isAlreadyCompressed:(BOOL)alreadyCompressed
             withPath:(NSString *)path
        toSaveContext:(id)context
{
  NSMutableDictionary<NSString *, NSFileWrapper *> *ser = context;
  ser[path] = [[NSFileWrapper alloc] initRegularFileWithContents:data];
}

- (BOOL)addFileContents:(NSURL *)originalFileURL
    isAlreadyCompressed:(BOOL)alreadyCompressed
               withPath:(NSString *)path
          toSaveContext:(id)context
                  error:(NSError *_Nullable __autoreleasing *_Nullable)outError
{
  NSMutableDictionary<NSString *, NSFileWrapper *> *ser = context;
  NSFileWrapper *w = [[NSFileWrapper alloc] initWithURL:originalFileURL options:0 error:outError];
  if (w) {
    ser[path] = w;
  }
  return w != nil;
}

static NSArray *commonPrefix(NSArray *first, NSArray *second)
{
  NSMutableArray *prefix = [NSMutableArray array];
  for (int i = 0;; i++) {
    if (i >= first.count) {
      return prefix;
    }
    if (i >= second.count) {
      return prefix;
    }
    if (![first[i] isEqual:second[i]]) {
      return prefix;
    }
    [prefix addObject:first[i]];
  }
}

// Convert NSDictionary<NSString *, NSFileWrapper (regular file) *> -> NSFileWrapper tree of directories and files
// Copy-paste from deprecated category on NSDictionary
+ (NSFileWrapper *)_recursiveTransformFileWrappers:(NSDictionary<NSString *, NSFileWrapper *> *)wrappers
                                  prefixComponents:(NSArray *)prefixComponents
{
  NSMutableDictionary<NSString *, NSFileWrapper *> *fileWrappers = [NSMutableDictionary dictionary];

  NSMutableSet *needsRecur = [NSMutableSet set];
  for (NSString *path in wrappers.keyEnumerator) {
    NSArray *pathComponents = [[path stringByDeletingLastPathComponent] pathComponents];
    NSArray *common = commonPrefix(pathComponents, prefixComponents);
    if (pathComponents.count > prefixComponents.count && common.count == prefixComponents.count) {
      // If we have more components than the prefix, we must recur on the one after the common prefix
      [needsRecur addObject:pathComponents[prefixComponents.count - 1 + 1]];
    } else if (common.count == prefixComponents.count) {
      // If we match prefixes, add to output directly
      NSString *fileName = [path lastPathComponent];

      // We found a copy of the file, so we can reference it!
      NSFileWrapper *file = wrappers[path];
      // Make sure it uses the name we want it saved as, not the name it has in the cache!
      file.preferredFilename = fileName;

      [fileWrappers setObject:file forKey:fileName];
    }
    // Otherwise, ignore this file
  }

  for (NSString *subPath in needsRecur) {
    NSArray *subPrefix = [prefixComponents arrayByAddingObject:subPath];
    NSFileWrapper *recur = [self _recursiveTransformFileWrappers:wrappers prefixComponents:subPrefix];
    if (recur) {
      [fileWrappers setObject:recur forKey:subPath];
    }
  }

  return [[NSFileWrapper alloc] initDirectoryWithFileWrappers:fileWrappers];
}

- (BOOL)completeSave:(id)result toURL:(NSURL *)saveURL error:(NSError **)outError
{
  NSFileManager *const fm = [NSFileManager defaultManager];

  NSURL *backUpURL = nil;
  if (NSString *const savePath = saveURL.path; savePath != nil && [fm fileExistsAtPath:saveURL.path]) {
    backUpURL = [DDocument randomTempURLForWriting];
    if (![fm moveItemAtURL:saveURL toURL:backUpURL error:nil]) {
      DEReportMustFix(@"Unable to move old bundle out of the way.");
      return NO;
    }
  }

  NSMutableDictionary *wrappers = result;
  NSFileWrapper *fw = [DBundleDocument _recursiveTransformFileWrappers:wrappers prefixComponents:@[]];

  // Passing the original contents URL doesn't work because we're not reusing file wrappers :(
  const BOOL success = [fw writeToURL:saveURL options:0 originalContentsURL:nil error:outError];

  // If we moved something out of the way, then handle it now.
  if (backUpURL != nil) {
    if (success) {
      // Remove the backup version.
      [fm removeItemAtURL:backUpURL error:nil];
    } else {
      // Move the backup back into place.
      if (![fm moveItemAtURL:backUpURL toURL:saveURL error:nil]) {
        DEReportMustFix(@"Unable to move old bundle back to original location on failed save.");
      }
    }
  }

  return success;
}

@end
